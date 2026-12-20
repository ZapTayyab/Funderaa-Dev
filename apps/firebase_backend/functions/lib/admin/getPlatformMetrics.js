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
exports.getPlatformMetrics = void 0;
const functions = __importStar(require("firebase-functions/v1"));
const helpers_1 = require("../utils/helpers");
exports.getPlatformMetrics = functions.https.onCall(async (data, context) => {
    var _a;
    const uid = (0, helpers_1.requireAuth)(context);
    const claimRole = context.auth.token.role;
    let isAdmin = claimRole === "admin";
    if (!isAdmin) {
        const userDoc = await helpers_1.db.collection("users").doc(uid).get();
        isAdmin = ((_a = userDoc.data()) === null || _a === void 0 ? void 0 : _a.role) === "admin";
    }
    if (!isAdmin)
        (0, helpers_1.forbidden)("Admin access required");
    const [usersSnap, startupsSnap, roundsSnap, investmentsSnap] = await Promise.all([
        helpers_1.db.collection("users").count().get(),
        helpers_1.db.collection("startups").count().get(),
        helpers_1.db.collection("fundingRounds").count().get(),
        helpers_1.db.collection("investments").get(),
    ]);
    const totalUsers = usersSnap.data().count;
    const totalStartups = startupsSnap.data().count;
    const totalRounds = roundsSnap.data().count;
    let totalRaised = 0;
    let totalInvestments = 0;
    investmentsSnap.forEach((doc) => {
        var _a;
        const d = doc.data();
        if (d.status === "confirmed") {
            totalRaised += (_a = d.amount) !== null && _a !== void 0 ? _a : 0;
            totalInvestments++;
        }
    });
    const pendingSnap = await helpers_1.db
        .collection("startups")
        .where("status", "==", "pending")
        .count()
        .get();
    return (0, helpers_1.success)({
        totalUsers,
        totalStartups,
        totalRounds,
        totalInvestments,
        totalRaised,
        pendingStartups: pendingSnap.data().count,
        generatedAt: new Date().toISOString(),
    }, "Metrics fetched");
});
//# sourceMappingURL=getPlatformMetrics.js.map