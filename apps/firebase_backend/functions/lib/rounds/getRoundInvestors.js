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
exports.getRoundInvestors = void 0;
const functions = __importStar(require("firebase-functions/v1"));
const validation_1 = require("../utils/validation");
const helpers_1 = require("../utils/helpers");
const types_1 = require("../payments/types");
exports.getRoundInvestors = functions.https.onCall(async (data, context) => {
    const uid = (0, helpers_1.requireAuth)(context);
    const input = (0, validation_1.validate)(validation_1.getRoundInvestorsSchema, data);
    const roundRef = helpers_1.db.collection(types_1.COLLECTIONS.fundingRounds).doc(input.roundId);
    const roundSnap = await roundRef.get();
    if (!roundSnap.exists) {
        (0, helpers_1.notFound)("Funding round not found.");
    }
    const round = roundSnap.data();
    const startupId = round.startupId;
    const startupSnap = await helpers_1.db.collection(types_1.COLLECTIONS.startups).doc(startupId).get();
    if (!startupSnap.exists) {
        (0, helpers_1.notFound)("Startup not found.");
    }
    const startup = startupSnap.data();
    if (startup.founderId !== uid) {
        (0, helpers_1.forbidden)("Only the startup founder can view round investors.");
    }
    const investmentsSnap = await helpers_1.db
        .collection(types_1.COLLECTIONS.investments)
        .where("roundId", "==", input.roundId)
        .get();
    const grouped = {};
    investmentsSnap.forEach((doc) => {
        const inv = doc.data();
        const paymentStatus = inv.paymentStatus || "";
        const status = inv.status || "";
        const isEligible = paymentStatus === "approved" ||
            paymentStatus === "committed" ||
            status === "confirmed";
        if (!isEligible)
            return;
        const investorId = inv.investorId;
        if (!investorId)
            return;
        const amount = Number(inv.amount || 0);
        if (!grouped[investorId]) {
            grouped[investorId] = {
                investorId,
                investorName: inv.investorName || "Investor",
                amount,
            };
        }
        else {
            grouped[investorId].amount += amount;
        }
    });
    const investors = Object.values(grouped);
    return (0, helpers_1.success)({ investors });
});
//# sourceMappingURL=getRoundInvestors.js.map