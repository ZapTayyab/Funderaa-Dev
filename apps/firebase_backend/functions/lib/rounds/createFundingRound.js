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
exports.createFundingRound = void 0;
const functions = __importStar(require("firebase-functions/v1"));
const admin = __importStar(require("firebase-admin"));
const uuid_1 = require("uuid");
const helpers_1 = require("../utils/helpers");
const validation_1 = require("../utils/validation");
exports.createFundingRound = functions.https.onCall(async (data, context) => {
    const uid = (0, helpers_1.requireAuth)(context);
    const input = (0, validation_1.validate)(validation_1.createRoundSchema, data);
    const startupDoc = await helpers_1.db
        .collection("startups")
        .doc(input.startupId)
        .get();
    if (!startupDoc.exists)
        (0, helpers_1.notFound)("Startup not found");
    const startup = startupDoc.data();
    if (startup.founderId !== uid) {
        (0, helpers_1.forbidden)("Only the startup founder can create funding rounds");
    }
    if (startup.status !== "approved") {
        (0, helpers_1.badRequest)("Startup must be approved before creating funding rounds");
    }
    const deadline = new Date(input.deadline);
    if (isNaN(deadline.getTime()) || deadline <= new Date()) {
        (0, helpers_1.badRequest)("Deadline must be a valid future date");
    }
    if (input.minInvestment >= input.targetAmount) {
        (0, helpers_1.badRequest)("Minimum investment must be less than target amount");
    }
    const roundId = (0, uuid_1.v4)();
    await helpers_1.db.collection("fundingRounds").doc(roundId).set({
        id: roundId,
        startupId: input.startupId,
        startupName: startup.name,
        founderId: uid,
        title: input.title,
        targetAmount: input.targetAmount,
        raisedAmount: 0,
        minInvestment: input.minInvestment,
        status: "draft",
        currency: "usd",
        settlementStatus: "unreleased",
        releasedAt: null,
        refundedAt: null,
        platformSuccessFeeAmount: 0,
        investorProcessingFeeAmount: 0,
        founderNetPayoutAmount: 0,
        deadline: admin.firestore.Timestamp.fromDate(deadline),
        investorCount: 0,
        createdAt: helpers_1.FieldValue.serverTimestamp(),
        updatedAt: helpers_1.FieldValue.serverTimestamp(),
    });
    // Create notification for admins
    await helpers_1.db.collection("notifications").add({
        userId: "admin_broadcast",
        type: "new_funding_round",
        title: "New Funding Round Draft",
        message: `A new funding round "${input.title}" has been created for ${startup.name} and is awaiting approval.`,
        data: { roundId, startupId: input.startupId },
        read: false,
        createdAt: helpers_1.FieldValue.serverTimestamp(),
    });
    functions.logger.info(`Funding round ${roundId} created for startup ${input.startupId} in draft status`);
    return (0, helpers_1.success)({ roundId }, "Funding round submitted for admin approval");
});
//# sourceMappingURL=createFundingRound.js.map