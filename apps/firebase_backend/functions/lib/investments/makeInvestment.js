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
exports.makeInvestment = void 0;
const functions = __importStar(require("firebase-functions/v1"));
const uuid_1 = require("uuid");
const helpers_1 = require("../utils/helpers");
const validation_1 = require("../utils/validation");
const types_1 = require("../payments/types");
exports.makeInvestment = functions.https.onCall(async (data, context) => {
    var _a, _b;
    const uid = (0, helpers_1.requireAuth)(context);
    const claimRole = context.auth.token.role;
    let userRole = claimRole;
    if (!userRole) {
        const userDoc = await helpers_1.db.collection("users").doc(uid).get();
        userRole = (_a = userDoc.data()) === null || _a === void 0 ? void 0 : _a.role;
    }
    if (userRole === "entrepreneur") {
        (0, helpers_1.forbidden)("Founders cannot invest. Use an investor account.");
    }
    const input = (0, validation_1.validate)(validation_1.makeInvestmentSchema, data);
    const investmentId = (_b = input.investmentId) !== null && _b !== void 0 ? _b : (0, uuid_1.v4)();
    await helpers_1.db.runTransaction(async (tx) => {
        var _a, _b;
        const roundRef = helpers_1.db.collection("fundingRounds").doc(input.roundId);
        const roundDoc = await tx.get(roundRef);
        if (!roundDoc.exists)
            (0, helpers_1.notFound)("Funding round not found");
        const round = roundDoc.data();
        if (round.status !== "open") {
            (0, helpers_1.badRequest)("This funding round is not open for investment");
        }
        const deadline = round.deadline.toDate();
        if (deadline < new Date()) {
            (0, helpers_1.badRequest)("This funding round has expired");
        }
        if (input.amount < round.minInvestment) {
            (0, helpers_1.badRequest)(`Minimum investment is $${round.minInvestment}. You provided $${input.amount}`);
        }
        const remaining = round.targetAmount - round.raisedAmount;
        if (input.amount > remaining) {
            (0, helpers_1.badRequest)(`Maximum available is $${remaining}. Round is almost full.`);
        }
        const userRef = helpers_1.db.collection("users").doc(uid);
        const userDoc = await tx.get(userRef);
        const investorName = (_b = (_a = userDoc.data()) === null || _a === void 0 ? void 0 : _a.displayName) !== null && _b !== void 0 ? _b : "Investor";
        const investmentRef = helpers_1.db.collection("investments").doc(investmentId);
        // Fees are derived server-side to keep settlement logic consistent with the Stripe pipeline.
        const breakdown = (0, types_1.computeMoneyBreakdown)({
            amount: input.amount,
            currency: "usd",
        });
        tx.set(investmentRef, {
            id: investmentId,
            investorId: uid,
            investorName,
            startupId: input.startupId,
            startupName: round.startupName,
            roundId: input.roundId,
            roundTitle: round.title,
            amount: breakdown.principalAmount,
            currency: breakdown.currency,
            investorProcessingFeeAmount: breakdown.investorProcessingFeeAmount,
            platformSuccessFeeAmount: breakdown.platformSuccessFeeAmount,
            totalChargeAmount: breakdown.totalChargeAmount,
            paymentIntentId: null,
            paymentStatus: "committed",
            settlementStatus: "unsettled",
            status: "confirmed",
            blockchainTxHash: null,
            stripePaymentIntentStatus: "mock_succeeded",
            committedAt: helpers_1.FieldValue.serverTimestamp(),
            createdAt: helpers_1.FieldValue.serverTimestamp(),
        });
        const newRaised = round.raisedAmount + input.amount;
        const newInvestorCount = round.investorCount + 1;
        const shouldClose = newRaised >= round.targetAmount;
        tx.update(roundRef, {
            raisedAmount: newRaised,
            investorCount: newInvestorCount,
            status: shouldClose ? "closed" : "open",
            updatedAt: helpers_1.FieldValue.serverTimestamp(),
        });
    });
    functions.logger.info(`Investment ${investmentId}: $${input.amount} by ${uid} in round ${input.roundId}`);
    return (0, helpers_1.success)({ investmentId, amount: input.amount }, "Investment confirmed successfully");
});
//# sourceMappingURL=makeInvestment.js.map