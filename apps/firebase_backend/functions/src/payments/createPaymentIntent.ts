import * as functions from "firebase-functions/v1";
import { v4 as uuidv4 } from "uuid";

import { validate } from "../utils/validation";
import {
  COLLECTIONS,
  CreatePaymentIntentInput,
  computeMoneyBreakdown,
  createPaymentIntentSchema,
  toStripeAmount,
  PaymentFeeBreakdownDto,
  throwPaymentError,
} from "./types";
import { requireAuth, db, FieldValue, forbidden, success } from "../utils/helpers";
import { runIdempotent } from "./idempotency";
import {
  createPaymentIntent as createStripePaymentIntent,
  ensureStripeConfigured,
} from "./stripeClient";

function getRoleFromContext(context: functions.https.CallableContext) {
  return (context.auth?.token as any)?.role as string | undefined;
}

export const createPaymentIntent = functions.https.onCall(
  async (data, context) => {
    const uid = requireAuth(context);

    const input = validate(
      createPaymentIntentSchema,
      data,
    ) as CreatePaymentIntentInput;

    if (input.investorId !== uid) {
      throwPaymentError({
        code: "permission_denied",
        httpCode: "permission-denied",
        message: "InvestorId does not match authenticated user.",
      });
    }

    const userRoleClaim = getRoleFromContext(context);
    let userRole = userRoleClaim;
    if (!userRole) {
      const userDoc = await db.collection(COLLECTIONS.users).doc(uid).get();
      userRole = (userDoc.data()?.role as string | undefined) ?? undefined;
    }
    if (userRole === "entrepreneur") {
      forbidden("Founders cannot invest. Use an investor account.");
    }

    await ensureStripeConfigured();

    const idempotencyKey = `createPaymentIntent:${input.roundId}:${uid}:${input.currency}:${input.amount}`;

    const result = await runIdempotent({
      key: idempotencyKey,
      meta: { roundId: input.roundId, investorId: uid },
      handler: async () => {
        // Re-validate eligibility inside the idempotent handler.
        const roundRef = db.collection(COLLECTIONS.fundingRounds).doc(input.roundId);
        const roundSnap = await roundRef.get();
        if (!roundSnap.exists) {
          throwPaymentError({
            code: "round_not_found",
            httpCode: "not-found",
            message: "Funding round not found.",
          });
        }

        const round = roundSnap.data() as any;
        if (round.status !== "open") {
          throwPaymentError({
            code: "round_not_open",
            httpCode: "failed-precondition",
            message: "Funding round is not open.",
          });
        }

        const deadlineTs = round.deadline;
        const deadline =
          deadlineTs?.toDate?.() instanceof Date
            ? deadlineTs.toDate()
            : new Date(deadlineTs);
        if (deadline.getTime() < Date.now()) {
          throwPaymentError({
            code: "round_expired",
            httpCode: "failed-precondition",
            message: "Funding round has expired.",
          });
        }

        const minInvestment = round.minInvestment as number;
        const targetAmount = round.targetAmount as number;
        const raisedAmount = round.raisedAmount as number;

        if (input.amount < minInvestment) {
          throwPaymentError({
            code: "amount_below_min",
            httpCode: "invalid-argument",
            message: `Minimum investment is $${minInvestment}.`,
            details: { minInvestment },
          });
        }

        const remaining = Math.max(0, targetAmount - raisedAmount);
        if (input.amount > remaining) {
          throwPaymentError({
            code: "amount_above_remaining",
            httpCode: "invalid-argument",
            message: `Maximum available is $${remaining}.`,
            details: { remaining },
          });
        }

        const startupRef = db.collection(COLLECTIONS.startups).doc(round.startupId);
        const startupSnap = await startupRef.get();
        const isSpecialCategory = startupSnap.data()?.isSpecialCategory ?? false;

        const currency = input.currency;
        const breakdown = computeMoneyBreakdown({
          amount: input.amount,
          currency,
          isSpecialCategory,
        });

        const investmentId = uuidv4();
        const clientSecretHolder: { clientSecret?: string } = {};

        functions.logger.info("createPaymentIntent: validated eligibility", {
          roundId: input.roundId,
          investorId: uid,
          investmentId,
          currency: breakdown.currency,
          principalAmount: breakdown.principalAmount,
          investorProcessingFeeAmount: breakdown.investorProcessingFeeAmount,
          platformSuccessFeeAmount: breakdown.platformSuccessFeeAmount,
          totalChargeAmount: breakdown.totalChargeAmount,
        });

        // 1) Create provisional Firestore investment doc first.
        await db.runTransaction(async (tx) => {
          const freshRound = await tx.get(roundRef);
          if (!freshRound.exists) {
            throwPaymentError({
              code: "round_not_found",
              httpCode: "not-found",
              message: "Funding round not found.",
            });
          }
          const r = freshRound.data() as any;
          if (r.status !== "open") {
            throwPaymentError({
              code: "round_not_open",
              httpCode: "failed-precondition",
              message: "Funding round is not open.",
            });
          }
          const rDeadline = r.deadline?.toDate?.() as Date;
          if (rDeadline && rDeadline.getTime() < Date.now()) {
            throwPaymentError({
              code: "round_expired",
              httpCode: "failed-precondition",
              message: "Funding round has expired.",
            });
          }

          const newInvestmentRef = db.collection(COLLECTIONS.investments).doc(investmentId);
          const existingInvestment = await tx.get(newInvestmentRef);
          if (existingInvestment.exists) {
            // Extremely unlikely (uuidv4 collision). Treat as already created.
            return;
          }

          const userRef = db.collection(COLLECTIONS.users).doc(uid);
          const userDoc = await tx.get(userRef);
          const investorName =
            (userDoc.data()?.displayName as string | undefined) ?? "Investor";

          tx.set(newInvestmentRef, {
            id: investmentId,
            investorId: uid,
            investorName,
            startupId: r.startupId as string,
            startupName: r.startupName as string,
            roundId: input.roundId,
            roundTitle: r.title as string,
            amount: breakdown.principalAmount,
            currency: breakdown.currency,
            investorProcessingFeeAmount: breakdown.investorProcessingFeeAmount,
            platformSuccessFeeAmount: breakdown.platformSuccessFeeAmount,
            totalChargeAmount: breakdown.totalChargeAmount,

            // New payment lifecycle fields
            paymentIntentId: null,
            paymentStatus: "payment_pending",
            settlementStatus: "unsettled",

            // Legacy UI compatibility: keep InvestmentStatus pending
            status: "pending",

            blockchainTxHash: null,
            createdAt: FieldValue.serverTimestamp(),
            updatedAt: FieldValue.serverTimestamp(),
          });
        });

        // 2) Create Stripe PaymentIntent
        const amountCents = toStripeAmount(breakdown.totalChargeAmount);
        const stripePaymentIntent = await createStripePaymentIntent({
          amountCents,
          currency,
          idempotencyKey,
          metadata: {
            investmentId,
            roundId: input.roundId,
            investorId: uid,
            currency,
            principalAmount: breakdown.principalAmount.toString(),
            investorProcessingFeeAmount: breakdown.investorProcessingFeeAmount.toString(),
            platformSuccessFeeAmount: breakdown.platformSuccessFeeAmount.toString(),
          },
        });

        clientSecretHolder.clientSecret = stripePaymentIntent.client_secret ?? undefined;

        functions.logger.info("createPaymentIntent: Stripe PaymentIntent created", {
          paymentIntentId: stripePaymentIntent.id,
          investmentId,
          roundId: input.roundId,
          status: stripePaymentIntent.status,
          amountCents,
        });

        // 3) Persist payment intent id back to Firestore.
        await db
          .collection(COLLECTIONS.investments)
          .doc(investmentId)
          .update({
            paymentIntentId: stripePaymentIntent.id,
            stripePaymentIntentStatus: stripePaymentIntent.status,
            updatedAt: FieldValue.serverTimestamp(),
          });

        const feeBreakdown: PaymentFeeBreakdownDto = {
          currency: breakdown.currency,
          principalAmount: breakdown.principalAmount,
          investorProcessingFeeAmount: breakdown.investorProcessingFeeAmount,
          platformSuccessFeeAmount: breakdown.platformSuccessFeeAmount,
          totalChargeAmount: breakdown.totalChargeAmount,
        };

        return success(
          {
            investmentId,
            paymentIntentId: stripePaymentIntent.id,
            clientSecret: clientSecretHolder.clientSecret,
            feeBreakdown,
          },
          "PaymentIntent created"
        );
      },
    });

    return result;
  },
);

