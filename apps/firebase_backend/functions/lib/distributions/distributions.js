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
exports.initiateDistribution = exports.initiateDistributionSchema = void 0;
const functions = __importStar(require("firebase-functions/v1"));
const zod_1 = require("zod");
const validation_1 = require("../utils/validation");
const helpers_1 = require("../utils/helpers");
const types_1 = require("../payments/types");
exports.initiateDistributionSchema = zod_1.z.object({
    roundId: zod_1.z.string().min(1),
    startupId: zod_1.z.string().min(1),
    startupName: zod_1.z.string().min(1),
    investors: zod_1.z
        .array(zod_1.z.object({
        investorId: zod_1.z.string().min(1),
        investmentIds: zod_1.z.array(zod_1.z.string().min(1)).min(1),
        profitAmountUsd: zod_1.z.number().positive(),
        ownershipPercent: zod_1.z.number().min(0),
        ownershipBasisPoints: zod_1.z.number().int().min(0),
        companyValuationAtDistribution: zod_1.z.number().positive(),
    }))
        .min(1),
});
exports.initiateDistribution = functions.https.onCall(async (data, context) => {
    const uid = (0, helpers_1.requireRole)(context, "entrepreneur");
    const input = (0, validation_1.validate)(exports.initiateDistributionSchema, data);
    const roundRef = helpers_1.db.collection(types_1.COLLECTIONS.fundingRounds).doc(input.roundId);
    const roundSnap = await roundRef.get();
    if (!roundSnap.exists) {
        throw new functions.https.HttpsError("not-found", "Funding round not found");
    }
    const round = roundSnap.data();
    if (round.founderId !== uid) {
        throw new functions.https.HttpsError("permission-denied", "Only the round founder can initiate distributions");
    }
    const batch = helpers_1.db.batch();
    for (const inv of input.investors) {
        for (const investmentId of inv.investmentIds) {
            const invRef = helpers_1.db
                .collection(types_1.COLLECTIONS.investments)
                .doc(investmentId);
            batch.update(invRef, {
                distributionStatus: "profit_available",
                profitAmountUsd: inv.profitAmountUsd,
                ownershipPercent: inv.ownershipPercent,
                ownershipBasisPoints: inv.ownershipBasisPoints,
                companyValuationAtDistribution: inv.companyValuationAtDistribution,
            });
        }
        const notifRef = helpers_1.db.collection(types_1.COLLECTIONS.notifications).doc();
        batch.set(notifRef, {
            userId: inv.investorId,
            type: "profit_available",
            title: "Profit Available for Distribution",
            message: `${input.startupName} has initiated a profit distribution. Submit your payout details to receive your funds.`,
            read: false,
            createdAt: helpers_1.FieldValue.serverTimestamp(),
            metadata: {
                roundId: input.roundId,
                startupId: input.startupId,
            },
        });
    }
    batch.update(roundRef, {
        totalDistributedUsd: helpers_1.FieldValue.increment(input.investors.reduce((s, i) => s + i.profitAmountUsd, 0)),
        lastDistributionAt: helpers_1.FieldValue.serverTimestamp(),
        distributionCount: helpers_1.FieldValue.increment(1),
    });
    await batch.commit();
    return (0, helpers_1.success)({ count: input.investors.length }, `Distribution initiated for ${input.investors.length} investor(s)`);
});
//# sourceMappingURL=distributions.js.map