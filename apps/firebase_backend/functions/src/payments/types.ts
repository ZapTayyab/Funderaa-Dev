import { z } from "zod";
import * as functions from "firebase-functions/v1";

// ----------------------------
// Fee rates (business logic)
// ----------------------------
export const INVESTOR_PROCESSING_FEE_RATE = 0.02; // 2%

// ----------------------------
// Firestore collection/field names
// ----------------------------
export const COLLECTIONS = {
  startups: "startups",
  investments: "investments",
  fundingRounds: "fundingRounds",
  users: "users",
  revenueRecords: "revenueRecords",
  idempotencyKeys: "idempotencyKeys",
  blockchainEvents: "blockchainEvents",
  paymentSubmissions: "paymentSubmissions",
  notifications: "notifications",
  config: "config",
};

export type StripeCurrency = "usd" | "eur" | "gbp";

export const stripeCurrencySchema = z
  .union([z.literal("usd"), z.literal("eur"), z.literal("gbp")])
  .default("usd");

export type MoneyBreakdown = {
  currency: StripeCurrency;
  principalAmount: number; // investment amount (what founder gets before platform fee)
  investorProcessingFeeAmount: number; // 2% processing fee
  platformSuccessFeeAmount: number; // 5% success fee (taken from principal)
  totalChargeAmount: number; // principal + investorProcessingFeeAmount
};

export function computeMoneyBreakdown(
  params: {
    amount: number;
    currency: StripeCurrency;
    isSpecialCategory?: boolean;
  },
): MoneyBreakdown {
  const principalAmount = params.amount;
  const investorProcessingFeeAmount =
    principalAmount * INVESTOR_PROCESSING_FEE_RATE;
  
  const platformSuccessFeeRate = params.isSpecialCategory ? 0.03 : 0.05;
  const platformSuccessFeeAmount =
    principalAmount * platformSuccessFeeRate;
  const totalChargeAmount = principalAmount + investorProcessingFeeAmount;

  // Keep cents-level rounding stable for Stripe transfers/refunds.
  const round2 = (n: number) => Math.round(n * 100) / 100;
  return {
    currency: params.currency,
    principalAmount: round2(principalAmount),
    investorProcessingFeeAmount: round2(investorProcessingFeeAmount),
    platformSuccessFeeAmount: round2(platformSuccessFeeAmount),
    totalChargeAmount: round2(totalChargeAmount),
  };
}

export function toStripeAmount(
  amount: number,
): number /* cents */ {
  return Math.round(amount * 100);
}

// ----------------------------
// Idempotency result types
// ----------------------------
export type IdempotencyStatus = "running" | "completed" | "failed";

export type PaymentFeeBreakdownDto = {
  currency: StripeCurrency;
  principalAmount: number;
  investorProcessingFeeAmount: number;
  platformSuccessFeeAmount: number;
  totalChargeAmount: number;
};

// ----------------------------
// Input schemas
// ----------------------------
export const createPaymentIntentSchema = z.object({
  roundId: z.string().min(1),
  // amount is the investment principal; ALL fee math is server-side.
  amount: z.number().positive(),
  investorId: z.string().min(1),
  currency: stripeCurrencySchema,
});

export const confirmInvestmentSchema = z.object({
  paymentIntentId: z.string().min(1),
  investmentId: z.string().min(1),
});

export const releaseFundsSchema = z.object({
  roundId: z.string().min(1),
});

export const refundRoundSchema = z.object({
  roundId: z.string().min(1),
});

export const submitPaymentProofSchema = z.object({
  investmentId: z.string().min(1),
  transactionId: z.string().min(1),
  paymentMethod: z.enum(["bank", "ubl", "easypaisa", "jazzcash"]),
  receiptBase64: z.string().min(100), // Expecting a long base64 string
  additionalNotes: z.string().max(200).optional(),
});

export const reviewPaymentSubmissionSchema = z.object({
  submissionId: z.string().min(1),
  action: z.enum(["approve", "reject"]),
  adminNote: z.string().optional(),
});

export const initializeManualInvestmentSchema = z.object({
  roundId: z.string().min(1),
  amount: z.number().positive(),
  startupId: z.string().min(1),
});

export type SubmitPaymentProofInput = z.infer<typeof submitPaymentProofSchema>;
export type ReviewPaymentSubmissionInput = z.infer<typeof reviewPaymentSubmissionSchema>;
export type InitializeManualInvestmentInput = z.infer<typeof initializeManualInvestmentSchema>;
export type CreatePaymentIntentInput = z.infer<typeof createPaymentIntentSchema>;
export type ConfirmInvestmentInput = z.infer<typeof confirmInvestmentSchema>;
export type ReleaseFundsInput = z.infer<typeof releaseFundsSchema>;
export type RefundRoundInput = z.infer<typeof refundRoundSchema>;

// ----------------------------
// Error codes (for logs + client UX)
// ----------------------------
export type PaymentErrorCode =
  | "stripe_config_missing"
  | "auth_required"
  | "permission_denied"
  | "invalid_input"
  | "round_not_found"
  | "round_not_open"
  | "round_expired"
  | "amount_below_min"
  | "amount_above_remaining"
  | "payment_intent_failed"
  | "payment_intent_not_succeeded"
  | "investment_not_found"
  | "already_committed"
  | "already_settled"
  | "already_exists"
  | "not_ready_to_settle"
  | "refund_not_allowed"
  | "idempotency_in_progress"
  | "stripe_transfer_failed"
  | "stripe_refund_failed"
  | "stripe_webhook_signature_invalid";

export function throwPaymentError(
  opts: {
    code: PaymentErrorCode;
    message: string;
    httpCode?:
      | "invalid-argument"
      | "permission-denied"
      | "unauthenticated"
      | "not-found"
      | "failed-precondition"
      | "already-exists"
      | "resource-exhausted"
      | "unavailable";
    details?: Record<string, unknown>;
  },
): never {
  const http =
    opts.httpCode ??
    // Map most errors to invalid-argument by default.
    "invalid-argument";
  throw new functions.https.HttpsError(http, opts.message, {
    errorCode: opts.code,
    ...(opts.details ?? {}),
  });
}

export function normalizeAuthRole(
  token: any,
): string | undefined {
  return token?.role as string | undefined;
}

// ----------------------------
// Stripe webhook types
// ----------------------------
export type StripeWebhookEventType =
  | "payment_intent.succeeded"
  | "payment_intent.payment_failed"
  | "charge.refunded"
  | "refund.updated"
  | "transfer.paid"
  | "transfer.failed";

