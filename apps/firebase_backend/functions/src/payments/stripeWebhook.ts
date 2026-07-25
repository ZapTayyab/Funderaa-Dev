import * as functions from "firebase-functions/v1";
import { runIdempotent } from "./idempotency";
import { COLLECTIONS } from "./types";
import { db, FieldValue } from "../utils/helpers";
import {
  constructStripeEvent,
  retrievePaymentIntent,
} from "./stripeClient";

function getHeader(req: functions.https.Request, headerName: string): string | undefined {
  const v = req.headers[headerName.toLowerCase()];
  if (Array.isArray(v)) return v[0];
  return v;
}

export const stripeWebhook = functions.https.onRequest(async (req, res) => {
  if (req.method !== "POST") {
    res.status(405).send("Method Not Allowed");
    return;
  }

  const signature = getHeader(req, "Stripe-Signature");
  if (!signature) {
    res.status(400).send("Missing Stripe signature header.");
    return;
  }

  // Firebase Functions v4 exposes rawBody.
  const rawBody = (req as any).rawBody as Buffer | undefined;
  if (!rawBody) {
    res.status(400).send("Missing rawBody for webhook verification.");
    return;
  }

  let event: any;
  try {
    event = constructStripeEvent({ rawBody, signature });
  } catch (err: any) {
    functions.logger.error("Stripe webhook signature verification failed.", err);
    res.status(400).send("Webhook signature verification failed.");
    return;
  }

  const eventId = event.id as string;
  const eventType = event.type as string;

  try {
    await runIdempotent({
      key: `stripeEvent:${eventId}`,
      meta: { eventType },
      handler: async () => {
        functions.logger.info("Stripe webhook event received", {
          eventId,
          eventType,
        });

        if (eventType === "payment_intent.succeeded") {
          const pi = event.data.object as any;
          const paymentIntentId = pi.id as string;
          const investmentId = pi.metadata?.investmentId as string | undefined;
          if (!investmentId) {
            functions.logger.warn("Missing investmentId in PaymentIntent metadata", {
              paymentIntentId,
            });
            return;
          }

          // Verify succeeded server-side
          const verified = await retrievePaymentIntent(paymentIntentId);
          if (verified.status !== "succeeded") return;

          const investmentRef = db.collection(COLLECTIONS.investments).doc(investmentId);
          const invSnap = await investmentRef.get();
          if (!invSnap.exists) return;
          const investment = invSnap.data() as any;
          const roundId = investment.roundId as string;
          const roundRef = db.collection(COLLECTIONS.fundingRounds).doc(roundId);

          await db.runTransaction(async (tx) => {
            const freshInvSnap = await tx.get(investmentRef);
            const freshRoundSnap = await tx.get(roundRef);

            if (!freshInvSnap.exists) return;
            const freshInv = freshInvSnap.data() as any;
            if (freshInv.paymentStatus === "committed") return;

            tx.set(
              investmentRef,
              {
                paymentStatus: "committed",
                status: "confirmed",
                settlementStatus: freshInv.settlementStatus ?? "unsettled",
                stripePaymentIntentStatus: verified.status,
                committedAt: FieldValue.serverTimestamp(),
                updatedAt: FieldValue.serverTimestamp(),
              },
              { merge: true }
            );

            if (!freshRoundSnap.exists) return;
            const round = freshRoundSnap.data() as any;
            const amount = (freshInv.amount as number) ?? 0;
            const newRaised = (round.raisedAmount as number) + amount;
            const newInvestorCount = (round.investorCount as number) + 1;
            const shouldClose = newRaised >= (round.targetAmount as number);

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

          await db.collection(COLLECTIONS.blockchainEvents).add({
            eventName: "InvestmentCommitted",
            investmentId,
            roundId,
            investorId: investment.investorId,
            paymentIntentId,
            amount: investment.amount,
            createdAt: FieldValue.serverTimestamp(),
            idempotencyKey: `InvestmentCommitted:${investmentId}`,
          });

          return;
        }

        if (eventType === "payment_intent.payment_failed") {
          const pi = event.data.object as any;
          const paymentIntentId = pi.id as string;
          const investmentId = pi.metadata?.investmentId as string | undefined;
          if (!investmentId) return;

          await db.collection(COLLECTIONS.investments).doc(investmentId).set(
            {
              paymentStatus: "failed",
              status: "failed",
              paymentIntentId: paymentIntentId,
              updatedAt: FieldValue.serverTimestamp(),
            },
            { merge: true },
          );
          return;
        }

        // Refund events - update investment settlement status.
        if (eventType === "charge.refunded" || eventType === "refund.updated") {
          const obj = event.data.object as any;
          const paymentIntentId = obj.payment_intent as string | undefined;
          if (!paymentIntentId) return;

          const refundId = (obj.id as string) ?? "";
          const snap = await db
            .collection(COLLECTIONS.investments)
            .where("paymentIntentId", "==", paymentIntentId)
            .get();

          if (snap.empty) return;

          const batch = db.batch();
          snap.docs.forEach((doc) => {
            const inv = doc.data() as any;
            if (inv.settlementStatus === "refunded") return;
            batch.set(
              doc.ref,
              {
                paymentStatus: "refunded",
                settlementStatus: "refunded",
                status: "refunded",
                refundedAt: FieldValue.serverTimestamp(),
                refundId,
                updatedAt: FieldValue.serverTimestamp(),
              },
              { merge: true }
            );
          });
          await batch.commit();
          return;
        }

        // Transfer events are informational; releaseFunds handles state updates.
        if (eventType === "transfer.paid" || eventType === "transfer.failed") {
          functions.logger.info("Stripe transfer event received", {
            eventId,
            eventType,
          });
          return;
        }

        // Default: ignore unknown event types safely.
      },
    });

    res.status(200).send({ received: true });
  } catch (err: any) {
    functions.logger.error("Stripe webhook handler failed", err);
    res.status(500).send({ received: false, error: String(err?.message ?? err) });
  }
});

