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
exports.initializeManualInvestmentSchema = exports.reviewPaymentSubmissionSchema = exports.submitPaymentProofSchema = exports.refundRoundSchema = exports.releaseFundsSchema = exports.confirmInvestmentSchema = exports.createPaymentIntentSchema = exports.stripeCurrencySchema = exports.COLLECTIONS = exports.INVESTOR_PROCESSING_FEE_RATE = void 0;
exports.computeMoneyBreakdown = computeMoneyBreakdown;
exports.toStripeAmount = toStripeAmount;
exports.throwPaymentError = throwPaymentError;
exports.normalizeAuthRole = normalizeAuthRole;
const zod_1 = require("zod");
const functions = __importStar(require("firebase-functions/v1"));
// ----------------------------
// Fee rates (business logic)
// ----------------------------
exports.INVESTOR_PROCESSING_FEE_RATE = 0.02; // 2%
// ----------------------------
// Firestore collection/field names
// ----------------------------
exports.COLLECTIONS = {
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
exports.stripeCurrencySchema = zod_1.z
    .union([zod_1.z.literal("usd"), zod_1.z.literal("eur"), zod_1.z.literal("gbp")])
    .default("usd");
function computeMoneyBreakdown(params) {
    const principalAmount = params.amount;
    const investorProcessingFeeAmount = principalAmount * exports.INVESTOR_PROCESSING_FEE_RATE;
    const platformSuccessFeeRate = params.isSpecialCategory ? 0.03 : 0.05;
    const platformSuccessFeeAmount = principalAmount * platformSuccessFeeRate;
    const totalChargeAmount = principalAmount + investorProcessingFeeAmount;
    // Keep cents-level rounding stable for Stripe transfers/refunds.
    const round2 = (n) => Math.round(n * 100) / 100;
    return {
        currency: params.currency,
        principalAmount: round2(principalAmount),
        investorProcessingFeeAmount: round2(investorProcessingFeeAmount),
        platformSuccessFeeAmount: round2(platformSuccessFeeAmount),
        totalChargeAmount: round2(totalChargeAmount),
    };
}
function toStripeAmount(amount) {
    return Math.round(amount * 100);
}
// ----------------------------
// Input schemas
// ----------------------------
exports.createPaymentIntentSchema = zod_1.z.object({
    roundId: zod_1.z.string().min(1),
    // amount is the investment principal; ALL fee math is server-side.
    amount: zod_1.z.number().positive(),
    investorId: zod_1.z.string().min(1),
    currency: exports.stripeCurrencySchema,
});
exports.confirmInvestmentSchema = zod_1.z.object({
    paymentIntentId: zod_1.z.string().min(1),
    investmentId: zod_1.z.string().min(1),
});
exports.releaseFundsSchema = zod_1.z.object({
    roundId: zod_1.z.string().min(1),
});
exports.refundRoundSchema = zod_1.z.object({
    roundId: zod_1.z.string().min(1),
});
exports.submitPaymentProofSchema = zod_1.z.object({
    investmentId: zod_1.z.string().min(1),
    transactionId: zod_1.z.string().min(1),
    paymentMethod: zod_1.z.enum(["bank", "ubl", "easypaisa", "jazzcash"]),
    receiptBase64: zod_1.z.string().min(100), // Expecting a long base64 string
    additionalNotes: zod_1.z.string().max(200).optional(),
});
exports.reviewPaymentSubmissionSchema = zod_1.z.object({
    submissionId: zod_1.z.string().min(1),
    action: zod_1.z.enum(["approve", "reject"]),
    adminNote: zod_1.z.string().optional(),
});
exports.initializeManualInvestmentSchema = zod_1.z.object({
    roundId: zod_1.z.string().min(1),
    amount: zod_1.z.number().positive(),
    startupId: zod_1.z.string().min(1),
});
function throwPaymentError(opts) {
    var _a, _b;
    const http = (_a = opts.httpCode) !== null && _a !== void 0 ? _a : 
    // Map most errors to invalid-argument by default.
    "invalid-argument";
    throw new functions.https.HttpsError(http, opts.message, Object.assign({ errorCode: opts.code }, ((_b = opts.details) !== null && _b !== void 0 ? _b : {})));
}
function normalizeAuthRole(token) {
    return token === null || token === void 0 ? void 0 : token.role;
}
//# sourceMappingURL=types.js.map