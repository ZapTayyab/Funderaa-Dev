import * as functions from "firebase-functions/v1";
import { validate } from "../utils/validation";
import {
  COLLECTIONS,
  releaseFundsSchema,
  ReleaseFundsInput,
  throwPaymentError,
} from "./types";
import { db, FieldValue, forbidden, requireAuth, success } from "../utils/helpers";
import { runIdempotent } from "./idempotency";
import { createTransfer } from "./stripeClient";

async function requireAdmin(context: functions.https.CallableContext): Promise<string> {
  const uid = requireAuth(context);
  const claimRole = context.auth?.token?.role as string | undefined;
  if (claimRole === "admin") return uid;

  const userDoc = await db.collection(COLLECTIONS.users).doc(uid).get();
  const role = userDoc.data()?.role as string | undefined;
  if (role !== "admin") {
    forbidden("Admin access required for releasing funds.");
  }
  return uid;
}

export const releaseFunds = functions.https.onCall(async (data, context) => {
  await requireAdmin(context);

  const input = validate(releaseFundsSchema, data) as ReleaseFundsInput;
  const roundId = input.roundId;

  const key = `releaseFunds:${roundId}`;

  return runIdempotent({
    key,
    meta: { roundId },
    handler: async () => {
      const roundRef = db.collection(COLLECTIONS.fundingRounds).doc(roundId);
      const roundSnap = await roundRef.get();
      if (!roundSnap.exists) {
        throwPaymentError({
          code: "round_not_found",
          httpCode: "not-found",
          message: "Funding round not found.",
        });
      }
      const round = roundSnap.data() as any;

      const settlementStatus = (round.settlementStatus as string | undefined) ?? "unreleased";
      if (settlementStatus === "released") {
        throwPaymentError({
          code: "already_settled",
          httpCode: "already-exists",
          message: "Round is already released.",
        });
      }
      if (settlementStatus === "releasing") {
        throwPaymentError({
          code: "idempotency_in_progress",
          httpCode: "resource-exhausted",
          message: "Round release is already in progress.",
        });
      }

      const targetAmount = round.targetAmount as number;
      const raisedAmount = round.raisedAmount as number;
      if (raisedAmount < targetAmount) {
        throwPaymentError({
          code: "not_ready_to_settle",
          httpCode: "failed-precondition",
          message: "Round target not reached yet.",
          details: { raisedAmount, targetAmount },
        });
      }

      // Aggregate committed-but-unsettled investments
      const committedSnap = await db.collection(COLLECTIONS.investments)
        .where("roundId", "==", roundId)
        .where("paymentStatus", "==", "committed")
        .where("settlementStatus", "==", "unsettled")
        .get();

      const investments = committedSnap.docs.map((d) => ({ id: d.id, data: d.data() as any }));
      if (investments.length === 0) {
        throwPaymentError({
          code: "not_ready_to_settle",
          httpCode: "failed-precondition",
          message: "No committed investments found to release.",
        });
      }

      const committedPrincipal = investments.reduce(
        (sum, inv) => sum + ((inv.data.amount as number) ?? 0),
        0,
      );
      const platformSuccessFeeAmount = investments.reduce(
        (sum, inv) => sum + ((inv.data.platformSuccessFeeAmount as number) ?? 0),
        0,
      );
      const investorProcessingFeeAmount = investments.reduce(
        (sum, inv) => sum + ((inv.data.investorProcessingFeeAmount as number) ?? 0),
        0,
      );
      const founderNetPayoutAmount = committedPrincipal - platformSuccessFeeAmount;

      functions.logger.info("releaseFunds: aggregated totals", {
        roundId,
        committedPrincipal,
        platformSuccessFeeAmount,
        investorProcessingFeeAmount,
        founderNetPayoutAmount,
        committedInvestments: investments.length,
      });

      const founderId = round.founderId as string;
      const founderSnap = await db.collection(COLLECTIONS.users).doc(founderId).get();
      const founderStripeAccountId = founderSnap.data()?.stripeAccountId as string | undefined;
      if (!founderStripeAccountId) {
        throwPaymentError({
          code: "stripe_transfer_failed",
          httpCode: "failed-precondition",
          message: "Missing founder Stripe connect account id (users.stripeAccountId).",
        });
      }

      // Lock round as "releasing" to prevent concurrent releases.
      await db.runTransaction(async (tx) => {
        const r = await tx.get(roundRef);
        if (!r.exists) return;
        const data = r.data() as any;
        const st = (data.settlementStatus as string | undefined) ?? "unreleased";
        if (st !== "unreleased") {
          throwPaymentError({
            code: "already_settled",
            httpCode: "failed-precondition",
            message: `Unexpected settlementStatus: ${st}`,
          });
        }
        tx.update(roundRef, {
          settlementStatus: "releasing",
          updatedAt: FieldValue.serverTimestamp(),
        });
      });

      // Transfer founder net payout to connect destination.
      const transfer = await createTransfer({
        amountCents: Math.round(founderNetPayoutAmount * 100),
        destinationAccountId: founderStripeAccountId,
        idempotencyKey: `transfer_founder:${roundId}`,
        currency: (round.currency as string | undefined) ?? "usd",
        metadata: {
          roundId,
          type: "founder_net_payout",
        },
      });

      functions.logger.info("releaseFunds: Stripe transfer created", {
        roundId,
        transferId: transfer.id,
        amountCents: transfer.amount,
        destination: founderStripeAccountId,
      });

      // Persist settlement state
      const revenueRecordRef = db.collection(COLLECTIONS.revenueRecords).doc();
      await db.runTransaction(async (tx) => {
        const r = await tx.get(roundRef);
        if (!r.exists) return;
        const data = r.data() as any;
        const st = (data.settlementStatus as string | undefined) ?? "unreleased";
        if (st !== "releasing") {
          throwPaymentError({
            code: "already_settled",
            httpCode: "failed-precondition",
            message: `Release lock missing (settlementStatus=${st}).`,
          });
        }

        tx.update(roundRef, {
          settlementStatus: "released",
          releasedAt: FieldValue.serverTimestamp(),
          platformSuccessFeeAmount,
          investorProcessingFeeAmount,
          founderNetPayoutAmount,
          founderStripeTransferId: transfer.id,
          updatedAt: FieldValue.serverTimestamp(),
          // Ensure round is not accepting further investments.
          status: "closed",
        });

        for (const inv of investments) {
          tx.set(
            db.collection(COLLECTIONS.investments).doc(inv.id),
            {
              settlementStatus: "settled",
              settledAt: FieldValue.serverTimestamp(),
              updatedAt: FieldValue.serverTimestamp(),
            },
            { merge: true }
          );
        }

        tx.set(revenueRecordRef, {
          id: revenueRecordRef.id,
          roundId,
          type: "platform_success_fee",
          currency: round.currency ?? "usd",
          platformSuccessFeeAmount,
          investorProcessingFeeAmount,
          platformRevenueAmount: platformSuccessFeeAmount + investorProcessingFeeAmount,
          createdAt: FieldValue.serverTimestamp(),
          updatedAt: FieldValue.serverTimestamp(),
        });
      });

      // Blockchain hooks (adapter: Firestore event enqueue)
      await db.collection(COLLECTIONS.blockchainEvents).add({
        eventName: "FundsReleased",
        roundId,
        founderId,
        transferId: transfer.id,
        founderNetPayoutAmount,
        committedPrincipal,
        createdAt: FieldValue.serverTimestamp(),
        idempotencyKey: `FundsReleased:${roundId}`,
      });
      await db.collection(COLLECTIONS.blockchainEvents).add({
        eventName: "PlatformFeeCollected",
        roundId,
        founderId,
        platformSuccessFeeAmount,
        investorProcessingFeeAmount,
        platformRevenueAmount: platformSuccessFeeAmount + investorProcessingFeeAmount,
        createdAt: FieldValue.serverTimestamp(),
        idempotencyKey: `PlatformFeeCollected:${roundId}`,
      });

      functions.logger.info("releaseFunds: settlement completed", {
        roundId,
        transferId: transfer.id,
      });

      return success(
        {
          roundId,
          committedPrincipal,
          platformSuccessFeeAmount,
          investorProcessingFeeAmount,
          founderNetPayoutAmount,
          transferId: transfer.id,
        },
        "Funds released and settlement completed",
      );
    },
  });
});

