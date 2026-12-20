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
exports.createPaymentIntent = void 0;
const functions = __importStar(require("firebase-functions/v1"));
const uuid_1 = require("uuid");
const validation_1 = require("../utils/validation");
const types_1 = require("./types");
const helpers_1 = require("../utils/helpers");
const idempotency_1 = require("./idempotency");
const stripeClient_1 = require("./stripeClient");
function getRoleFromContext(context) {
    var _a, _b;
    return (_b = (_a = context.auth) === null || _a === void 0 ? void 0 : _a.token) === null || _b === void 0 ? void 0 : _b.role;
}
exports.createPaymentIntent = functions.https.onCall(async (data, context) => {
    var _a, _b;
    const uid = (0, helpers_1.requireAuth)(context);
    const input = (0, validation_1.validate)(types_1.createPaymentIntentSchema, data);
    if (input.investorId !== uid) {
        (0, types_1.throwPaymentError)({
            code: "permission_denied",
            httpCode: "permission-denied",
            message: "InvestorId does not match authenticated user.",
        });
    }
    const userRoleClaim = getRoleFromContext(context);
    let userRole = userRoleClaim;
    if (!userRole) {
        const userDoc = await helpers_1.db.collection(types_1.COLLECTIONS.users).doc(uid).get();
        userRole = (_b = (_a = userDoc.data()) === null || _a === void 0 ? void 0 : _a.role) !== null && _b !== void 0 ? _b : undefined;
    }
    if (userRole === "entrepreneur") {
        (0, helpers_1.forbidden)("Founders cannot invest. Use an investor account.");
    }
    await (0, stripeClient_1.ensureStripeConfigured)();
    const idempotencyKey = `createPaymentIntent:${input.roundId}:${uid}:${input.currency}:${input.amount}`;
    const result = await (0, idempotency_1.runIdempotent)({
        key: idempotencyKey,
        meta: { roundId: input.roundId, investorId: uid },
        handler: async () => {
            var _a, _b, _c, _d;
            // Re-validate eligibility inside the idempotent handler.
            const roundRef = helpers_1.db.collection(types_1.COLLECTIONS.fundingRounds).doc(input.roundId);
            const roundSnap = await roundRef.get();
            if (!roundSnap.exists) {
                (0, types_1.throwPaymentError)({
                    code: "round_not_found",
                    httpCode: "not-found",
                    message: "Funding round not found.",
                });
            }
            const round = roundSnap.data();
            if (round.status !== "open") {
                (0, types_1.throwPaymentError)({
                    code: "round_not_open",
                    httpCode: "failed-precondition",
                    message: "Funding round is not open.",
                });
            }
            const deadlineTs = round.deadline;
            const deadline = ((_a = deadlineTs === null || deadlineTs === void 0 ? void 0 : deadlineTs.toDate) === null || _a === void 0 ? void 0 : _a.call(deadlineTs)) instanceof Date
                ? deadlineTs.toDate()
                : new Date(deadlineTs);
            if (deadline.getTime() < Date.now()) {
                (0, types_1.throwPaymentError)({
                    code: "round_expired",
                    httpCode: "failed-precondition",
                    message: "Funding round has expired.",
                });
            }
            const minInvestment = round.minInvestment;
            const targetAmount = round.targetAmount;
            const raisedAmount = round.raisedAmount;
            if (input.amount < minInvestment) {
                (0, types_1.throwPaymentError)({
                    code: "amount_below_min",
                    httpCode: "invalid-argument",
                    message: `Minimum investment is $${minInvestment}.`,
                    details: { minInvestment },
                });
            }
            const remaining = Math.max(0, targetAmount - raisedAmount);
            if (input.amount > remaining) {
                (0, types_1.throwPaymentError)({
                    code: "amount_above_remaining",
                    httpCode: "invalid-argument",
                    message: `Maximum available is $${remaining}.`,
                    details: { remaining },
                });
            }
            const startupRef = helpers_1.db.collection(types_1.COLLECTIONS.startups).doc(round.startupId);
            const startupSnap = await startupRef.get();
            const isSpecialCategory = (_c = (_b = startupSnap.data()) === null || _b === void 0 ? void 0 : _b.isSpecialCategory) !== null && _c !== void 0 ? _c : false;
            const currency = input.currency;
            const breakdown = (0, types_1.computeMoneyBreakdown)({
                amount: input.amount,
                currency,
                isSpecialCategory,
            });
            const investmentId = (0, uuid_1.v4)();
            const clientSecretHolder = {};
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
            await helpers_1.db.runTransaction(async (tx) => {
                var _a, _b, _c, _d;
                const freshRound = await tx.get(roundRef);
                if (!freshRound.exists) {
                    (0, types_1.throwPaymentError)({
                        code: "round_not_found",
                        httpCode: "not-found",
                        message: "Funding round not found.",
                    });
                }
                const r = freshRound.data();
                if (r.status !== "open") {
                    (0, types_1.throwPaymentError)({
                        code: "round_not_open",
                        httpCode: "failed-precondition",
                        message: "Funding round is not open.",
                    });
                }
                const rDeadline = (_b = (_a = r.deadline) === null || _a === void 0 ? void 0 : _a.toDate) === null || _b === void 0 ? void 0 : _b.call(_a);
                if (rDeadline && rDeadline.getTime() < Date.now()) {
                    (0, types_1.throwPaymentError)({
                        code: "round_expired",
                        httpCode: "failed-precondition",
                        message: "Funding round has expired.",
                    });
                }
                const newInvestmentRef = helpers_1.db.collection(types_1.COLLECTIONS.investments).doc(investmentId);
                const existingInvestment = await tx.get(newInvestmentRef);
                if (existingInvestment.exists) {
                    // Extremely unlikely (uuidv4 collision). Treat as already created.
                    return;
                }
                const userRef = helpers_1.db.collection(types_1.COLLECTIONS.users).doc(uid);
                const userDoc = await tx.get(userRef);
                const investorName = (_d = (_c = userDoc.data()) === null || _c === void 0 ? void 0 : _c.displayName) !== null && _d !== void 0 ? _d : "Investor";
                tx.set(newInvestmentRef, {
                    id: investmentId,
                    investorId: uid,
                    investorName,
                    startupId: r.startupId,
                    startupName: r.startupName,
                    roundId: input.roundId,
                    roundTitle: r.title,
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
                    createdAt: helpers_1.FieldValue.serverTimestamp(),
                    updatedAt: helpers_1.FieldValue.serverTimestamp(),
                });
            });
            // 2) Create Stripe PaymentIntent
            const amountCents = (0, types_1.toStripeAmount)(breakdown.totalChargeAmount);
            const stripePaymentIntent = await (0, stripeClient_1.createPaymentIntent)({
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
            clientSecretHolder.clientSecret = (_d = stripePaymentIntent.client_secret) !== null && _d !== void 0 ? _d : undefined;
            functions.logger.info("createPaymentIntent: Stripe PaymentIntent created", {
                paymentIntentId: stripePaymentIntent.id,
                investmentId,
                roundId: input.roundId,
                status: stripePaymentIntent.status,
                amountCents,
            });
            // 3) Persist payment intent id back to Firestore.
            await helpers_1.db
                .collection(types_1.COLLECTIONS.investments)
                .doc(investmentId)
                .update({
                paymentIntentId: stripePaymentIntent.id,
                stripePaymentIntentStatus: stripePaymentIntent.status,
                updatedAt: helpers_1.FieldValue.serverTimestamp(),
            });
            const feeBreakdown = {
                currency: breakdown.currency,
                principalAmount: breakdown.principalAmount,
                investorProcessingFeeAmount: breakdown.investorProcessingFeeAmount,
                platformSuccessFeeAmount: breakdown.platformSuccessFeeAmount,
                totalChargeAmount: breakdown.totalChargeAmount,
            };
            return (0, helpers_1.success)({
                investmentId,
                paymentIntentId: stripePaymentIntent.id,
                clientSecret: clientSecretHolder.clientSecret,
                feeBreakdown,
            }, "PaymentIntent created");
        },
    });
    return result;
});
//# sourceMappingURL=createPaymentIntent.js.map