"use strict";
var __createBinding = (this && this.__createBinding) || (Object.create ? (function(o, m, k, k2) {
    if (k2 === undefined) k2 = k;
    var desc = Object.getOwnPropertyDescriptor(m, k);
    if (!desc || ("get" in desc ? !m.__esModule : desc.writable || desc.configurable)) {
      desc = { enumerable: true, get: function() { return m[k]; } };
    }
    Object.defineProperty(o, k2, desc);
}) : (function(o, m, k, k2) {
    if (k2 === undefined) k2 = k;
    o[k2] = m[k];
}));
var __setModuleDefault = (this && this.__setModuleDefault) || (Object.create ? (function(o, v) {
    Object.defineProperty(o, "default", { enumerable: true, value: v });
}) : function(o, v) {
    o["default"] = v;
});
var __importStar = (this && this.__importStar) || (function () {
    var ownKeys = function(o) {
        ownKeys = Object.getOwnPropertyNames || function (o) {
            var ar = [];
            for (var k in o) if (Object.prototype.hasOwnProperty.call(o, k)) ar[ar.length] = k;
            return ar;
        };
        return ownKeys(o);
    };
    return function (mod) {
        if (mod && mod.__esModule) return mod;
        var result = {};
        if (mod != null) for (var k = ownKeys(mod), i = 0; i < k.length; i++) if (k[i] !== "default") __createBinding(result, mod, k[i]);
        __setModuleDefault(result, mod);
        return result;
    };
})();
Object.defineProperty(exports, "__esModule", { value: true });
exports.stripeWebhook = void 0;
const functions = __importStar(require("firebase-functions/v1"));
const idempotency_1 = require("./idempotency");
const types_1 = require("./types");
const helpers_1 = require("../utils/helpers");
const stripeClient_1 = require("./stripeClient");
function getHeader(req, headerName) {
    const v = req.headers[headerName.toLowerCase()];
    if (Array.isArray(v))
        return v[0];
    return v;
}
exports.stripeWebhook = functions.https.onRequest(async (req, res) => {
    var _a;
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
    const rawBody = req.rawBody;
    if (!rawBody) {
        res.status(400).send("Missing rawBody for webhook verification.");
        return;
    }
    let event;
    try {
        event = (0, stripeClient_1.constructStripeEvent)({ rawBody, signature });
    }
    catch (err) {
        functions.logger.error("Stripe webhook signature verification failed.", err);
        res.status(400).send("Webhook signature verification failed.");
        return;
    }
    const eventId = event.id;
    const eventType = event.type;
    try {
        await (0, idempotency_1.runIdempotent)({
            key: `stripeEvent:${eventId}`,
            meta: { eventType },
            handler: async () => {
                var _a, _b, _c;
                functions.logger.info("Stripe webhook event received", {
                    eventId,
                    eventType,
                });
                if (eventType === "payment_intent.succeeded") {
                    const pi = event.data.object;
                    const paymentIntentId = pi.id;
                    const investmentId = (_a = pi.metadata) === null || _a === void 0 ? void 0 : _a.investmentId;
                    if (!investmentId) {
                        functions.logger.warn("Missing investmentId in PaymentIntent metadata", {
                            paymentIntentId,
                        });
                        return;
                    }
                    // Verify succeeded server-side
                    const verified = await (0, stripeClient_1.retrievePaymentIntent)(paymentIntentId);
                    if (verified.status !== "succeeded")
                        return;
                    const investmentRef = helpers_1.db.collection(types_1.COLLECTIONS.investments).doc(investmentId);
                    const invSnap = await investmentRef.get();
                    if (!invSnap.exists)
                        return;
                    const investment = invSnap.data();
                    const roundId = investment.roundId;
                    const roundRef = helpers_1.db.collection(types_1.COLLECTIONS.fundingRounds).doc(roundId);
                    await helpers_1.db.runTransaction(async (tx) => {
                        var _a, _b;
                        const freshInvSnap = await tx.get(investmentRef);
                        const freshRoundSnap = await tx.get(roundRef);
                        if (!freshInvSnap.exists)
                            return;
                        const freshInv = freshInvSnap.data();
                        if (freshInv.paymentStatus === "committed")
                            return;
                        tx.set(investmentRef, {
                            paymentStatus: "committed",
                            status: "confirmed",
                            settlementStatus: (_a = freshInv.settlementStatus) !== null && _a !== void 0 ? _a : "unsettled",
                            stripePaymentIntentStatus: verified.status,
                            committedAt: helpers_1.FieldValue.serverTimestamp(),
                            updatedAt: helpers_1.FieldValue.serverTimestamp(),
                        }, { merge: true });
                        if (!freshRoundSnap.exists)
                            return;
                        const round = freshRoundSnap.data();
                        const amount = (_b = freshInv.amount) !== null && _b !== void 0 ? _b : 0;
                        const newRaised = round.raisedAmount + amount;
                        const newInvestorCount = round.investorCount + 1;
                        const shouldClose = newRaised >= round.targetAmount;
                        tx.set(roundRef, {
                            raisedAmount: newRaised,
                            investorCount: newInvestorCount,
                            status: shouldClose ? "closed" : "open",
                            updatedAt: helpers_1.FieldValue.serverTimestamp(),
                        }, { merge: true });
                    });
                    await helpers_1.db.collection(types_1.COLLECTIONS.blockchainEvents).add({
                        eventName: "InvestmentCommitted",
                        investmentId,
                        roundId,
                        investorId: investment.investorId,
                        paymentIntentId,
                        amount: investment.amount,
                        createdAt: helpers_1.FieldValue.serverTimestamp(),
                        idempotencyKey: `InvestmentCommitted:${investmentId}`,
                    });
                    return;
                }
                if (eventType === "payment_intent.payment_failed") {
                    const pi = event.data.object;
                    const paymentIntentId = pi.id;
                    const investmentId = (_b = pi.metadata) === null || _b === void 0 ? void 0 : _b.investmentId;
                    if (!investmentId)
                        return;
                    await helpers_1.db.collection(types_1.COLLECTIONS.investments).doc(investmentId).set({
                        paymentStatus: "failed",
                        status: "failed",
                        paymentIntentId: paymentIntentId,
                        updatedAt: helpers_1.FieldValue.serverTimestamp(),
                    }, { merge: true });
                    return;
                }
                // Refund events - update investment settlement status.
                if (eventType === "charge.refunded" || eventType === "refund.updated") {
                    const obj = event.data.object;
                    const paymentIntentId = obj.payment_intent;
                    if (!paymentIntentId)
                        return;
                    const refundId = (_c = obj.id) !== null && _c !== void 0 ? _c : "";
                    const snap = await helpers_1.db
                        .collection(types_1.COLLECTIONS.investments)
                        .where("paymentIntentId", "==", paymentIntentId)
                        .get();
                    if (snap.empty)
                        return;
                    const batch = helpers_1.db.batch();
                    snap.docs.forEach((doc) => {
                        const inv = doc.data();
                        if (inv.settlementStatus === "refunded")
                            return;
                        batch.set(doc.ref, {
                            paymentStatus: "refunded",
                            settlementStatus: "refunded",
                            status: "refunded",
                            refundedAt: helpers_1.FieldValue.serverTimestamp(),
                            refundId,
                            updatedAt: helpers_1.FieldValue.serverTimestamp(),
                        }, { merge: true });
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
    }
    catch (err) {
        functions.logger.error("Stripe webhook handler failed", err);
        res.status(500).send({ received: false, error: String((_a = err === null || err === void 0 ? void 0 : err.message) !== null && _a !== void 0 ? _a : err) });
    }
});
//# sourceMappingURL=stripeWebhook.js.map