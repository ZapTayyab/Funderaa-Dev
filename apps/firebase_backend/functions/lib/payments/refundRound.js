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
exports.refundRound = void 0;
const functions = __importStar(require("firebase-functions/v1"));
const validation_1 = require("../utils/validation");
const types_1 = require("./types");
const helpers_1 = require("../utils/helpers");
const idempotency_1 = require("./idempotency");
const stripeClient_1 = require("./stripeClient");
async function requireAdmin(context) {
    var _a, _b, _c;
    const uid = (0, helpers_1.requireAuth)(context);
    const claimRole = (_b = (_a = context.auth) === null || _a === void 0 ? void 0 : _a.token) === null || _b === void 0 ? void 0 : _b.role;
    if (claimRole === "admin")
        return;
    const userDoc = await helpers_1.db.collection(types_1.COLLECTIONS.users).doc(uid).get();
    const role = (_c = userDoc.data()) === null || _c === void 0 ? void 0 : _c.role;
    if (role !== "admin") {
        (0, helpers_1.forbidden)("Admin access required for refunds.");
    }
}
function isRoundExpired(round) {
    var _a, _b;
    const deadline = (_b = (_a = round === null || round === void 0 ? void 0 : round.deadline) === null || _a === void 0 ? void 0 : _a.toDate) === null || _b === void 0 ? void 0 : _b.call(_a);
    if (!deadline)
        return false;
    return deadline.getTime() < Date.now();
}
exports.refundRound = functions.https.onCall(async (data, context) => {
    await requireAdmin(context);
    const input = (0, validation_1.validate)(types_1.refundRoundSchema, data);
    const roundId = input.roundId;
    const key = `refundRound:${roundId}`;
    return (0, idempotency_1.runIdempotent)({
        key,
        meta: { roundId },
        handler: async () => {
            var _a;
            const roundRef = helpers_1.db.collection(types_1.COLLECTIONS.fundingRounds).doc(roundId);
            const roundSnap = await roundRef.get();
            if (!roundSnap.exists) {
                (0, types_1.throwPaymentError)({
                    code: "round_not_found",
                    httpCode: "not-found",
                    message: "Funding round not found.",
                });
            }
            const round = roundSnap.data();
            const settlementStatus = (_a = round.settlementStatus) !== null && _a !== void 0 ? _a : "unreleased";
            if (settlementStatus === "released") {
                (0, types_1.throwPaymentError)({
                    code: "refund_not_allowed",
                    httpCode: "failed-precondition",
                    message: "Cannot refund a released round.",
                });
            }
            if (settlementStatus === "refunded") {
                (0, types_1.throwPaymentError)({
                    code: "already_settled",
                    httpCode: "already-exists",
                    message: "Round is already refunded.",
                });
            }
            if (settlementStatus === "refunding") {
                (0, types_1.throwPaymentError)({
                    code: "idempotency_in_progress",
                    httpCode: "resource-exhausted",
                    message: "Round refund is already in progress.",
                });
            }
            // Eligibility: failed/expired/cancelled
            const targetAmount = round.targetAmount;
            const raisedAmount = round.raisedAmount;
            const deadlineExpired = isRoundExpired(round);
            const cancelled = round.status === "cancelled";
            const failed = round.status === "closed" && raisedAmount < targetAmount;
            const eligible = cancelled || deadlineExpired || failed;
            if (!eligible) {
                (0, types_1.throwPaymentError)({
                    code: "refund_not_allowed",
                    httpCode: "failed-precondition",
                    message: "Round is not eligible for refund yet.",
                    details: { cancelled, deadlineExpired, failed, raisedAmount, targetAmount },
                });
            }
            // Query committed-but-unsettled investments
            const investmentsSnap = await helpers_1.db.collection(types_1.COLLECTIONS.investments)
                .where("roundId", "==", roundId)
                .where("paymentStatus", "==", "committed")
                .where("settlementStatus", "==", "unsettled")
                .get();
            const investments = investmentsSnap.docs.map((d) => ({ id: d.id, data: d.data() }));
            functions.logger.info("refundRound: aggregated investments", {
                roundId,
                count: investments.length,
            });
            if (investments.length === 0) {
                // Nothing to refund; still mark round as refunded if target not reached?
                await roundRef.update({
                    settlementStatus: "refunded",
                    refundedAt: helpers_1.FieldValue.serverTimestamp(),
                    updatedAt: helpers_1.FieldValue.serverTimestamp(),
                });
                return (0, helpers_1.success)({ roundId }, "No investments to refund. Round marked refunded.");
            }
            // Lock refund state
            await helpers_1.db.runTransaction(async (tx) => {
                var _a;
                const r = await tx.get(roundRef);
                if (!r.exists)
                    return;
                const data = r.data();
                const st = (_a = data.settlementStatus) !== null && _a !== void 0 ? _a : "unreleased";
                if (st !== "unreleased") {
                    (0, types_1.throwPaymentError)({
                        code: "already_settled",
                        httpCode: "failed-precondition",
                        message: `Unexpected settlementStatus: ${st}`,
                    });
                }
                tx.update(roundRef, {
                    settlementStatus: "refunding",
                    updatedAt: helpers_1.FieldValue.serverTimestamp(),
                });
            });
            // Refund each investment
            const refundResults = [];
            functions.logger.info("refundRound: starting Stripe refunds", {
                roundId,
                investments: investments.length,
            });
            for (const inv of investments) {
                const paymentIntentId = inv.data.paymentIntentId;
                const totalChargeAmount = inv.data.totalChargeAmount;
                const amountCents = Math.round(totalChargeAmount * 100);
                const refund = await (0, stripeClient_1.refundPaymentIntent)({
                    paymentIntentId,
                    amountCents,
                    reason: "round_refund",
                    idempotencyKey: `refund:${inv.id}`,
                });
                refundResults.push({ investmentId: inv.id, refundId: refund.id });
            }
            const refundIdByInvestmentId = new Map(refundResults.map((r) => [r.investmentId, r.refundId]));
            // Persist refund state + blockchain hooks
            await helpers_1.db.runTransaction(async (tx) => {
                var _a;
                const r = await tx.get(roundRef);
                if (!r.exists)
                    return;
                const data = r.data();
                const st = (_a = data.settlementStatus) !== null && _a !== void 0 ? _a : "unreleased";
                if (st !== "refunding") {
                    (0, types_1.throwPaymentError)({
                        code: "already_settled",
                        httpCode: "failed-precondition",
                        message: `Refund lock missing (settlementStatus=${st}).`,
                    });
                }
                tx.update(roundRef, {
                    settlementStatus: "refunded",
                    refundedAt: helpers_1.FieldValue.serverTimestamp(),
                    status: cancelled ? "cancelled" : data.status,
                    updatedAt: helpers_1.FieldValue.serverTimestamp(),
                });
                for (const inv of investments) {
                    const refundId = refundIdByInvestmentId.get(inv.id);
                    tx.update(helpers_1.db.collection(types_1.COLLECTIONS.investments).doc(inv.id), {
                        settlementStatus: "refunded",
                        paymentStatus: "refunded",
                        status: "refunded",
                        refundedAt: helpers_1.FieldValue.serverTimestamp(),
                        refundId: refundId !== null && refundId !== void 0 ? refundId : null,
                        updatedAt: helpers_1.FieldValue.serverTimestamp(),
                    });
                }
                return;
            });
            // Blockchain hook: InvestorRefunded (adapter: Firestore event enqueue)
            for (const inv of investments) {
                await helpers_1.db.collection(types_1.COLLECTIONS.blockchainEvents).add({
                    eventName: "InvestorRefunded",
                    roundId,
                    investmentId: inv.id,
                    investorId: inv.data.investorId,
                    paymentIntentId: inv.data.paymentIntentId,
                    amount: inv.data.amount,
                    totalChargeAmount: inv.data.totalChargeAmount,
                    createdAt: helpers_1.FieldValue.serverTimestamp(),
                    idempotencyKey: `InvestorRefunded:${inv.id}`,
                });
            }
            functions.logger.info("refundRound: completed", {
                roundId,
                refunds: refundResults.length,
            });
            return (0, helpers_1.success)({
                roundId,
                refundedInvestments: refundResults,
            }, "Round refunded successfully");
        },
    });
});
//# sourceMappingURL=refundRound.js.map