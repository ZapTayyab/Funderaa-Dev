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
exports.releaseFunds = void 0;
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
        return uid;
    const userDoc = await helpers_1.db.collection(types_1.COLLECTIONS.users).doc(uid).get();
    const role = (_c = userDoc.data()) === null || _c === void 0 ? void 0 : _c.role;
    if (role !== "admin") {
        (0, helpers_1.forbidden)("Admin access required for releasing funds.");
    }
    return uid;
}
exports.releaseFunds = functions.https.onCall(async (data, context) => {
    await requireAdmin(context);
    const input = (0, validation_1.validate)(types_1.releaseFundsSchema, data);
    const roundId = input.roundId;
    const key = `releaseFunds:${roundId}`;
    return (0, idempotency_1.runIdempotent)({
        key,
        meta: { roundId },
        handler: async () => {
            var _a, _b, _c;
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
                    code: "already_settled",
                    httpCode: "already-exists",
                    message: "Round is already released.",
                });
            }
            if (settlementStatus === "releasing") {
                (0, types_1.throwPaymentError)({
                    code: "idempotency_in_progress",
                    httpCode: "resource-exhausted",
                    message: "Round release is already in progress.",
                });
            }
            const targetAmount = round.targetAmount;
            const raisedAmount = round.raisedAmount;
            if (raisedAmount < targetAmount) {
                (0, types_1.throwPaymentError)({
                    code: "not_ready_to_settle",
                    httpCode: "failed-precondition",
                    message: "Round target not reached yet.",
                    details: { raisedAmount, targetAmount },
                });
            }
            // Aggregate committed-but-unsettled investments
            const committedSnap = await helpers_1.db.collection(types_1.COLLECTIONS.investments)
                .where("roundId", "==", roundId)
                .where("paymentStatus", "==", "committed")
                .where("settlementStatus", "==", "unsettled")
                .get();
            const investments = committedSnap.docs.map((d) => ({ id: d.id, data: d.data() }));
            if (investments.length === 0) {
                (0, types_1.throwPaymentError)({
                    code: "not_ready_to_settle",
                    httpCode: "failed-precondition",
                    message: "No committed investments found to release.",
                });
            }
            const committedPrincipal = investments.reduce((sum, inv) => { var _a; return sum + ((_a = inv.data.amount) !== null && _a !== void 0 ? _a : 0); }, 0);
            const platformSuccessFeeAmount = investments.reduce((sum, inv) => { var _a; return sum + ((_a = inv.data.platformSuccessFeeAmount) !== null && _a !== void 0 ? _a : 0); }, 0);
            const investorProcessingFeeAmount = investments.reduce((sum, inv) => { var _a; return sum + ((_a = inv.data.investorProcessingFeeAmount) !== null && _a !== void 0 ? _a : 0); }, 0);
            const founderNetPayoutAmount = committedPrincipal - platformSuccessFeeAmount;
            functions.logger.info("releaseFunds: aggregated totals", {
                roundId,
                committedPrincipal,
                platformSuccessFeeAmount,
                investorProcessingFeeAmount,
                founderNetPayoutAmount,
                committedInvestments: investments.length,
            });
            const founderId = round.founderId;
            const founderSnap = await helpers_1.db.collection(types_1.COLLECTIONS.users).doc(founderId).get();
            const founderStripeAccountId = (_b = founderSnap.data()) === null || _b === void 0 ? void 0 : _b.stripeAccountId;
            if (!founderStripeAccountId) {
                (0, types_1.throwPaymentError)({
                    code: "stripe_transfer_failed",
                    httpCode: "failed-precondition",
                    message: "Missing founder Stripe connect account id (users.stripeAccountId).",
                });
            }
            // Lock round as "releasing" to prevent concurrent releases.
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
                    settlementStatus: "releasing",
                    updatedAt: helpers_1.FieldValue.serverTimestamp(),
                });
            });
            // Transfer founder net payout to connect destination.
            const transfer = await (0, stripeClient_1.createTransfer)({
                amountCents: Math.round(founderNetPayoutAmount * 100),
                destinationAccountId: founderStripeAccountId,
                idempotencyKey: `transfer_founder:${roundId}`,
                currency: (_c = round.currency) !== null && _c !== void 0 ? _c : "usd",
                metadata: {
                    roundId,
                    type: "founder_net_payout",
                },
            });
            functions.logger.info("releaseFunds: Stripe transfer created", {
                roundId,
                transferId: transfer.id,
                amountCents: transfer.amount,
                destination: founderStripeAccountId,
            });
            // Persist settlement state
            const revenueRecordRef = helpers_1.db.collection(types_1.COLLECTIONS.revenueRecords).doc();
            await helpers_1.db.runTransaction(async (tx) => {
                var _a, _b;
                const r = await tx.get(roundRef);
                if (!r.exists)
                    return;
                const data = r.data();
                const st = (_a = data.settlementStatus) !== null && _a !== void 0 ? _a : "unreleased";
                if (st !== "releasing") {
                    (0, types_1.throwPaymentError)({
                        code: "already_settled",
                        httpCode: "failed-precondition",
                        message: `Release lock missing (settlementStatus=${st}).`,
                    });
                }
                tx.update(roundRef, {
                    settlementStatus: "released",
                    releasedAt: helpers_1.FieldValue.serverTimestamp(),
                    platformSuccessFeeAmount,
                    investorProcessingFeeAmount,
                    founderNetPayoutAmount,
                    founderStripeTransferId: transfer.id,
                    updatedAt: helpers_1.FieldValue.serverTimestamp(),
                    // Ensure round is not accepting further investments.
                    status: "closed",
                });
                for (const inv of investments) {
                    tx.set(helpers_1.db.collection(types_1.COLLECTIONS.investments).doc(inv.id), {
                        settlementStatus: "settled",
                        settledAt: helpers_1.FieldValue.serverTimestamp(),
                        updatedAt: helpers_1.FieldValue.serverTimestamp(),
                    }, { merge: true });
                }
                tx.set(revenueRecordRef, {
                    id: revenueRecordRef.id,
                    roundId,
                    type: "platform_success_fee",
                    currency: (_b = round.currency) !== null && _b !== void 0 ? _b : "usd",
                    platformSuccessFeeAmount,
                    investorProcessingFeeAmount,
                    platformRevenueAmount: platformSuccessFeeAmount + investorProcessingFeeAmount,
                    createdAt: helpers_1.FieldValue.serverTimestamp(),
                    updatedAt: helpers_1.FieldValue.serverTimestamp(),
                });
            });
            // Blockchain hooks (adapter: Firestore event enqueue)
            await helpers_1.db.collection(types_1.COLLECTIONS.blockchainEvents).add({
                eventName: "FundsReleased",
                roundId,
                founderId,
                transferId: transfer.id,
                founderNetPayoutAmount,
                committedPrincipal,
                createdAt: helpers_1.FieldValue.serverTimestamp(),
                idempotencyKey: `FundsReleased:${roundId}`,
            });
            await helpers_1.db.collection(types_1.COLLECTIONS.blockchainEvents).add({
                eventName: "PlatformFeeCollected",
                roundId,
                founderId,
                platformSuccessFeeAmount,
                investorProcessingFeeAmount,
                platformRevenueAmount: platformSuccessFeeAmount + investorProcessingFeeAmount,
                createdAt: helpers_1.FieldValue.serverTimestamp(),
                idempotencyKey: `PlatformFeeCollected:${roundId}`,
            });
            functions.logger.info("releaseFunds: settlement completed", {
                roundId,
                transferId: transfer.id,
            });
            return (0, helpers_1.success)({
                roundId,
                committedPrincipal,
                platformSuccessFeeAmount,
                investorProcessingFeeAmount,
                founderNetPayoutAmount,
                transferId: transfer.id,
            }, "Funds released and settlement completed");
        },
    });
});
//# sourceMappingURL=releaseFunds.js.map