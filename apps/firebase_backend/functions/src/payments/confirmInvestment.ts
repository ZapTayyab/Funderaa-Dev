import * as functions from "firebase-functions/v1";
import { validate } from "../utils/validation";
import {
  COLLECTIONS,
  ConfirmInvestmentInput,
  confirmInvestmentSchema,
  throwPaymentError,
} from "./types";
import {
  db,
  FieldValue,
  requireAuth,
  forbidden,
  success,
} from "../utils/helpers";
import { runIdempotent } from "./idempotency";
import { retrievePaymentIntent } from "./stripeClient";

function readRoundIdFromInvestment(inv: any): string {
  return inv?.roundId as string;
}

export const confirmInvestment = functions.https.onCall(
  async (data, context) => {
    const uid = requireAuth(context);

    const input = validate(confirmInvestmentSchema, data) as ConfirmInvestmentInput;
    const idempotencyKey = `confirmInvestment:${input.paymentIntentId}:${input.investmentId}`;

    return runIdempotent({
      key: idempotencyKey,
      meta: { paymentIntentId: input.paymentIntentId, investmentId: input.investmentId },
      handler: async () => {
        functions.logger.info("confirmInvestment: start", {
          paymentIntentId: input.paymentIntentId,
          investmentId: input.investmentId,
          investorId: uid,
        });

        const investmentRef = db
          .collection(COLLECTIONS.investments)
          .doc(input.investmentId);
        const invSnap = await investmentRef.get();
        if (!invSnap.exists) {
          throwPaymentError({
            code: "investment_not_found",
            httpCode: "not-found",
            message: "Investment not found.",
          });
        }
        const investment = invSnap.data() as any;

        if (investment.investorId !== uid) {
          forbidden("You can only confirm your own investments.");
        }
        if (investment.paymentIntentId !== input.paymentIntentId) {
          throwPaymentError({
            code: "payment_intent_failed",
            httpCode: "invalid-argument",
            message: "paymentIntentId does not match investment.",
          });
        }

        // Verify Stripe succeeded server-side.
        const pi = await retrievePaymentIntent(input.paymentIntentId);
        if (pi.status !== "succeeded") {
          throwPaymentError({
            code: "payment_intent_not_succeeded",
            httpCode: "failed-precondition",
            message: "PaymentIntent is not succeeded.",
            details: { status: pi.status },
          });
        }

        // Atomic commit + round aggregation
        const roundId = readRoundIdFromInvestment(investment);
        const roundRef = db.collection(COLLECTIONS.fundingRounds).doc(roundId);

        await db.runTransaction(async (tx) => {
          const freshInvSnap = await tx.get(investmentRef);
          if (!freshInvSnap.exists) {
            throwPaymentError({
              code: "investment_not_found",
              httpCode: "not-found",
              message: "Investment not found.",
            });
          }
          const freshInv = freshInvSnap.data() as any;

          if (freshInv.paymentStatus === "committed") {
            // Idempotent: already committed.
            return;
          }
          if (freshInv.paymentIntentId !== input.paymentIntentId) {
            throwPaymentError({
              code: "payment_intent_failed",
              httpCode: "invalid-argument",
              message: "paymentIntentId mismatch.",
            });
          }

          const amount = (freshInv.amount as number) ?? 0;
          if (amount <= 0) {
            throwPaymentError({
              code: "invalid_input",
              httpCode: "invalid-argument",
              message: "Investment amount is invalid.",
            });
          }

          const freshRoundSnap = await tx.get(roundRef);
          if (!freshRoundSnap.exists) {
            throwPaymentError({
              code: "round_not_found",
              httpCode: "not-found",
              message: "Funding round not found.",
            });
          }
          const round = freshRoundSnap.data() as any;
          if (round.status !== "open" && round.status !== "closed") {
            throwPaymentError({
              code: "round_not_open",
              httpCode: "failed-precondition",
              message: "Funding round is not eligible for commitment.",
            });
          }

          const newRaised = (round.raisedAmount as number) + amount;
          const newInvestorCount = (round.investorCount as number) + 1;
          const shouldClose = newRaised >= (round.targetAmount as number);

          tx.set(
            investmentRef,
            {
              paymentStatus: "committed",
              settlementStatus: freshInv.settlementStatus ?? "unsettled",
              status: "confirmed",
              stripePaymentIntentStatus: pi.status,
              committedAt: FieldValue.serverTimestamp(),
              updatedAt: FieldValue.serverTimestamp(),
            },
            { merge: true }
          );

          tx.set(
            roundRef,
            {
              raisedAmount: newRaised,
              investorCount: newInvestorCount,
              status: shouldClose ? "closed" : "open",
              updatedAt: FieldValue.serverTimestamp(),
            },
            { merge: true }
          );
        });

        functions.logger.info("confirmInvestment: committed successfully", {
          paymentIntentId: input.paymentIntentId,
          investmentId: input.investmentId,
          roundId,
        });

        // Blockchain hook: InvestmentCommitted (adapter is Firestore event enqueue).
        await db.collection(COLLECTIONS.blockchainEvents).add({
          eventName: "InvestmentCommitted",
          investmentId: input.investmentId,
          roundId: roundId,
          investorId: uid,
          paymentIntentId: input.paymentIntentId,
          amount: investment.amount,
          createdAt: FieldValue.serverTimestamp(),
          // Useful for dedupe/observability
          idempotencyKey: `InvestmentCommitted:${input.investmentId}`,
        });

        return success(
          { investmentId: input.investmentId, paymentIntentId: input.paymentIntentId },
          "Investment committed successfully",
        );
      },
    });
  },
);

