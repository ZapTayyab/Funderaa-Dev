import Stripe from "stripe";
import * as functions from "firebase-functions/v1";

const secretKey = process.env.STRIPE_SECRET_KEY;
const webhookSecret = process.env.STRIPE_WEBHOOK_SECRET;

if (!secretKey) {
  functions.logger.warn(
    "Stripe secret key is missing (STRIPE_SECRET_KEY). Stripe calls will fail.",
  );
}

export const stripe = new Stripe(secretKey || "sk_test_unused", {
  typescript: true,
});

export const stripeWebhookSecret = webhookSecret;

export async function ensureStripeConfigured(): Promise<void> {
  if (!secretKey) {
    throw new functions.https.HttpsError(
      "failed-precondition",
      "Stripe is not configured (STRIPE_SECRET_KEY missing).",
    );
  }
  if (!stripeWebhookSecret) {
    throw new functions.https.HttpsError(
      "failed-precondition",
      "Stripe webhook is not configured (STRIPE_WEBHOOK_SECRET missing).",
    );
  }
}

export function constructStripeEvent(params: {
  rawBody: Buffer;
  signature: string;
  // Optional override for local testing
  webhookSecretOverride?: string;
}): Stripe.Event {
  const secret = params.webhookSecretOverride ?? stripeWebhookSecret;
  if (!secret) {
    throw new functions.https.HttpsError(
      "failed-precondition",
      "Missing STRIPE_WEBHOOK_SECRET.",
    );
  }
  return stripe.webhooks.constructEvent(
    params.rawBody,
    params.signature,
    secret,
  );
}

export async function createPaymentIntent(params: {
  amountCents: number;
  currency: string;
  idempotencyKey: string;
  metadata: Record<string, string>;
}): Promise<Stripe.PaymentIntent> {
  return stripe.paymentIntents.create(
    {
      amount: params.amountCents,
      currency: params.currency,
      // Confirmed client-side; server just creates.
      automatic_payment_methods: { enabled: true },
      metadata: params.metadata,
    },
    { idempotencyKey: params.idempotencyKey },
  );
}

export async function retrievePaymentIntent(paymentIntentId: string) {
  return stripe.paymentIntents.retrieve(paymentIntentId);
}

export async function refundPaymentIntent(params: {
  paymentIntentId: string;
  amountCents?: number;
  reason?: string;
  idempotencyKey: string;
}): Promise<Stripe.Refund> {
  return stripe.refunds.create(
    {
      payment_intent: params.paymentIntentId,
      amount: params.amountCents,
      reason: params.reason as any,
    },
    { idempotencyKey: params.idempotencyKey },
  );
}

export async function createTransfer(params: {
  amountCents: number;
  destinationAccountId: string;
  idempotencyKey: string;
  metadata: Record<string, string>;
  currency: string;
}): Promise<Stripe.Transfer> {
  return stripe.transfers.create(
    {
      amount: params.amountCents,
      currency: params.currency,
      destination: params.destinationAccountId,
      metadata: params.metadata,
    },
    { idempotencyKey: params.idempotencyKey },
  );
}

