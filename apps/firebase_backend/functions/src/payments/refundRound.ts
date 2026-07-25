import * as functions from "firebase-functions/v1";
import { validate } from "../utils/validation";
import {
  COLLECTIONS,
  refundRoundSchema,
  RefundRoundInput,
  throwPaymentError,
} from "./types";
import {
  db,
  FieldValue,
  forbidden,
  requireAuth,
  success,
} from "../utils/helpers";
import { runIdempotent } from "./idempotency";
import { refundPaymentIntent } from "./stripeClient";

async function requireAdmin(context: functions.https.CallableContext): Promise<void> {
  const uid = requireAuth(context);
  const claimRole = context.auth?.token?.role as string | undefined;
  if (claimRole === "admin") return;
  const userDoc = await db.collection(COLLECTIONS.users).doc(uid).get();
  const role = userDoc.data()?.role as string | undefined;
  if (role !== "admin") {
    forbidden("Admin access required for refunds.");
  }
}

function isRoundExpired(round: any): boolean {
  const deadline = round?.deadline?.toDate?.() as Date | undefined;
  if (!deadline) return false;
  return deadline.getTime() < Date.now();
}

export const refundRound = functions.https.onCall(async (data, context) => {
  await requireAdmin(context);
  const input = validate(refundRoundSchema, data) as RefundRoundInput;
  const roundId = input.roundId;

  const key = `refundRound:${roundId}`;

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
          code: "refund_not_allowed",
          httpCode: "failed-precondition",
          message: "Cannot refund a released round.",
        });
      }
      if (settlementStatus === "refunded") {
        throwPaymentError({
          code: "already_settled",
          httpCode: "already-exists",
          message: "Round is already refunded.",
        });
      }
      if (settlementStatus === "refunding") {
        throwPaymentError({
          code: "idempotency_in_progress",
          httpCode: "resource-exhausted",
          message: "Round refund is already in progress.",
        });
      }

      // Eligibility: failed/expired/cancelled
      const targetAmount = round.targetAmount as number;
      const raisedAmount = round.raisedAmount as number;
      const deadlineExpired = isRoundExpired(round);
      const cancelled = round.status === "cancelled";
      const failed = round.status === "closed" && raisedAmount < targetAmount;

      const eligible = cancelled || deadlineExpired || failed;
      if (!eligible) {
        throwPaymentError({
          code: "refund_not_allowed",
          httpCode: "failed-precondition",
          message: "Round is not eligible for refund yet.",
          details: { cancelled, deadlineExpired, failed, raisedAmount, targetAmount },
        });
      }

      // Query committed-but-unsettled investments
      const investmentsSnap = await db.collection(COLLECTIONS.investments)
        .where("roundId", "==", roundId)
        .where("paymentStatus", "==", "committed")
        .where("settlementStatus", "==", "unsettled")
        .get();

      const investments = investmentsSnap.docs.map((d) => ({ id: d.id, data: d.data() as any }));
      functions.logger.info("refundRound: aggregated investments", {
        roundId,
        count: investments.length,
      });
      if (investments.length === 0) {
        // Nothing to refund; still mark round as refunded if target not reached?
        await roundRef.update({
          settlementStatus: "refunded",
          refundedAt: FieldValue.serverTimestamp(),
          updatedAt: FieldValue.serverTimestamp(),
        });
        return success({ roundId }, "No investments to refund. Round marked refunded.");
      }

      // Lock refund state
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
          settlementStatus: "refunding",
          updatedAt: FieldValue.serverTimestamp(),
        });
      });

      // Refund each investment
      const refundResults: Array<{ investmentId: string; refundId: string }> = [];
      functions.logger.info("refundRound: starting Stripe refunds", {
        roundId,
        investments: investments.length,
      });
      for (const inv of investments) {
        const paymentIntentId = inv.data.paymentIntentId as string;
        const totalChargeAmount = inv.data.totalChargeAmount as number;
        const amountCents = Math.round(totalChargeAmount * 100);
        const refund = await refundPaymentIntent({
          paymentIntentId,
          amountCents,
          reason: "round_refund",
          idempotencyKey: `refund:${inv.id}`,
        });
        refundResults.push({ investmentId: inv.id, refundId: refund.id });
      }
      const refundIdByInvestmentId = new Map(
        refundResults.map((r) => [r.investmentId, r.refundId]),
      );

      // Persist refund state + blockchain hooks
      await db.runTransaction(async (tx) => {
        const r = await tx.get(roundRef);
        if (!r.exists) return;
        const data = r.data() as any;
        const st = (data.settlementStatus as string | undefined) ?? "unreleased";
        if (st !== "refunding") {
          throwPaymentError({
            code: "already_settled",
            httpCode: "failed-precondition",
            message: `Refund lock missing (settlementStatus=${st}).`,
          });
        }

        tx.update(roundRef, {
          settlementStatus: "refunded",
          refundedAt: FieldValue.serverTimestamp(),
          status: cancelled ? "cancelled" : data.status,
          updatedAt: FieldValue.serverTimestamp(),
        });

        for (const inv of investments) {
          const refundId = refundIdByInvestmentId.get(inv.id);
          tx.update(db.collection(COLLECTIONS.investments).doc(inv.id), {
            settlementStatus: "refunded",
            paymentStatus: "refunded",
            status: "refunded",
            refundedAt: FieldValue.serverTimestamp(),
            refundId: refundId ?? null,
            updatedAt: FieldValue.serverTimestamp(),
          });
        }

        return;
      });

      // Blockchain hook: InvestorRefunded (adapter: Firestore event enqueue)
      for (const inv of investments) {
        await db.collection(COLLECTIONS.blockchainEvents).add({
          eventName: "InvestorRefunded",
          roundId,
          investmentId: inv.id,
          investorId: inv.data.investorId,
          paymentIntentId: inv.data.paymentIntentId,
          amount: inv.data.amount,
          totalChargeAmount: inv.data.totalChargeAmount,
          createdAt: FieldValue.serverTimestamp(),
          idempotencyKey: `InvestorRefunded:${inv.id}`,
        });
      }

      functions.logger.info("refundRound: completed", {
        roundId,
        refunds: refundResults.length,
      });

      return success(
        {
          roundId,
          refundedInvestments: refundResults,
        },
        "Round refunded successfully",
      );
    },
  });
});

