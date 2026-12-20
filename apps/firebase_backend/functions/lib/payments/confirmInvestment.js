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
exports.confirmInvestment = void 0;
const functions = __importStar(require("firebase-functions/v1"));
const validation_1 = require("../utils/validation");
const types_1 = require("./types");
const helpers_1 = require("../utils/helpers");
const idempotency_1 = require("./idempotency");
const stripeClient_1 = require("./stripeClient");
function readRoundIdFromInvestment(inv) {
    return inv === null || inv === void 0 ? void 0 : inv.roundId;
}
exports.confirmInvestment = functions.https.onCall(async (data, context) => {
    const uid = (0, helpers_1.requireAuth)(context);
    const input = (0, validation_1.validate)(types_1.confirmInvestmentSchema, data);
    const idempotencyKey = `confirmInvestment:${input.paymentIntentId}:${input.investmentId}`;
    return (0, idempotency_1.runIdempotent)({
        key: idempotencyKey,
        meta: { paymentIntentId: input.paymentIntentId, investmentId: input.investmentId },
        handler: async () => {
            functions.logger.info("confirmInvestment: start", {
                paymentIntentId: input.paymentIntentId,
                investmentId: input.investmentId,
                investorId: uid,
            });
            const investmentRef = helpers_1.db
                .collection(types_1.COLLECTIONS.investments)
                .doc(input.investmentId);
            const invSnap = await investmentRef.get();
            if (!invSnap.exists) {
                (0, types_1.throwPaymentError)({
                    code: "investment_not_found",
                    httpCode: "not-found",
                    message: "Investment not found.",
                });
            }
            const investment = invSnap.data();
            if (investment.investorId !== uid) {
                (0, helpers_1.forbidden)("You can only confirm your own investments.");
            }
            if (investment.paymentIntentId !== input.paymentIntentId) {
                (0, types_1.throwPaymentError)({
                    code: "payment_intent_failed",
                    httpCode: "invalid-argument",
                    message: "paymentIntentId does not match investment.",
                });
            }
            // Verify Stripe succeeded server-side.
            const pi = await (0, stripeClient_1.retrievePaymentIntent)(input.paymentIntentId);
            if (pi.status !== "succeeded") {
                (0, types_1.throwPaymentError)({
                    code: "payment_intent_not_succeeded",
                    httpCode: "failed-precondition",
                    message: "PaymentIntent is not succeeded.",
                    details: { status: pi.status },
                });
            }
            // Atomic commit + round aggregation
            const roundId = readRoundIdFromInvestment(investment);
            const roundRef = helpers_1.db.collection(types_1.COLLECTIONS.fundingRounds).doc(roundId);
            await helpers_1.db.runTransaction(async (tx) => {
                var _a, _b;
                const freshInvSnap = await tx.get(investmentRef);
                if (!freshInvSnap.exists) {
                    (0, types_1.throwPaymentError)({
                        code: "investment_not_found",
                        httpCode: "not-found",
                        message: "Investment not found.",
                    });
                }
                const freshInv = freshInvSnap.data();
                if (freshInv.paymentStatus === "committed") {
                    // Idempotent: already committed.
                    return;
                }
                if (freshInv.paymentIntentId !== input.paymentIntentId) {
                    (0, types_1.throwPaymentError)({
                        code: "payment_intent_failed",
                        httpCode: "invalid-argument",
                        message: "paymentIntentId mismatch.",
                    });
                }
                const amount = (_a = freshInv.amount) !== null && _a !== void 0 ? _a : 0;
                if (amount <= 0) {
                    (0, types_1.throwPaymentError)({
                        code: "invalid_input",
                        httpCode: "invalid-argument",
                        message: "Investment amount is invalid.",
                    });
                }
                const freshRoundSnap = await tx.get(roundRef);
                if (!freshRoundSnap.exists) {
                    (0, types_1.throwPaymentError)({
                        code: "round_not_found",
                        httpCode: "not-found",
                        message: "Funding round not found.",
                    });
                }
                const round = freshRoundSnap.data();
                if (round.status !== "open" && round.status !== "closed") {
                    (0, types_1.throwPaymentError)({
                        code: "round_not_open",
                        httpCode: "failed-precondition",
                        message: "Funding round is not eligible for commitment.",
                    });
                }
                const newRaised = round.raisedAmount + amount;
                const newInvestorCount = round.investorCount + 1;
                const shouldClose = newRaised >= round.targetAmount;
                tx.set(investmentRef, {
                    paymentStatus: "committed",
                    settlementStatus: (_b = freshInv.settlementStatus) !== null && _b !== void 0 ? _b : "unsettled",
                    status: "confirmed",
                    stripePaymentIntentStatus: pi.status,
                    committedAt: helpers_1.FieldValue.serverTimestamp(),
                    updatedAt: helpers_1.FieldValue.serverTimestamp(),
                }, { merge: true });
                tx.set(roundRef, {
                    raisedAmount: newRaised,
                    investorCount: newInvestorCount,
                    status: shouldClose ? "closed" : "open",
                    updatedAt: helpers_1.FieldValue.serverTimestamp(),
                }, { merge: true });
            });
            functions.logger.info("confirmInvestment: committed successfully", {
                paymentIntentId: input.paymentIntentId,
                investmentId: input.investmentId,
                roundId,
            });
            // Blockchain hook: InvestmentCommitted (adapter is Firestore event enqueue).
            await helpers_1.db.collection(types_1.COLLECTIONS.blockchainEvents).add({
                eventName: "InvestmentCommitted",
                investmentId: input.investmentId,
                roundId: roundId,
                investorId: uid,
                paymentIntentId: input.paymentIntentId,
                amount: investment.amount,
                createdAt: helpers_1.FieldValue.serverTimestamp(),
                // Useful for dedupe/observability
                idempotencyKey: `InvestmentCommitted:${input.investmentId}`,
            });
            return (0, helpers_1.success)({ investmentId: input.investmentId, paymentIntentId: input.paymentIntentId }, "Investment committed successfully");
        },
    });
});
//# sourceMappingURL=confirmInvestment.js.map