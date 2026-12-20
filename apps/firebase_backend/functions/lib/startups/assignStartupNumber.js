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
exports.assignStartupNumber = void 0;
const functions = __importStar(require("firebase-functions/v1"));
const helpers_1 = require("../utils/helpers");
/**
 * Retroactively assigns unique FDR numbers to startups currently missing one
 * or having the default FDR-000000.
 */
exports.assignStartupNumber = functions.https.onCall(async (data, context) => {
    var _a, _b, _c;
    // 1. Auth & Admin Check
    if (!context.auth) {
        throw new functions.https.HttpsError("unauthenticated", "Must be logged in.");
    }
    const userRef = helpers_1.db.collection("users").doc(context.auth.uid);
    const userDoc = await userRef.get();
    if (((_a = userDoc.data()) === null || _a === void 0 ? void 0 : _a.role) !== "admin") {
        (0, helpers_1.forbidden)("Only administrators can assign startup numbers retroactively.");
    }
    const startupId = data === null || data === void 0 ? void 0 : data.startupId;
    // 2. Identify startups needing a number
    let snapshots;
    if (startupId) {
        const doc = await helpers_1.db.collection("startups").doc(startupId).get();
        if (!doc.exists || (((_b = doc.data()) === null || _b === void 0 ? void 0 : _b.startupNumber) !== "FDR-000000" && ((_c = doc.data()) === null || _c === void 0 ? void 0 : _c.startupNumber))) {
            return (0, helpers_1.success)({ count: 0 }, "Startup already has a number or does not exist.");
        }
        snapshots = { docs: [doc] };
    }
    else {
        snapshots = await helpers_1.db.collection("startups")
            .where("startupNumber", "==", "FDR-000000")
            .get();
    }
    if (snapshots.docs.length === 0) {
        return (0, helpers_1.success)({ count: 0 }, "No startups require number assignment.");
    }
    let assignedCount = 0;
    // 3. Process in individual transactions to ensure unique numbers
    for (const doc of snapshots.docs) {
        await helpers_1.db.runTransaction(async (transaction) => {
            var _a, _b;
            const counterRef = helpers_1.db.collection("_counters").doc("startups");
            const counterDoc = await transaction.get(counterRef);
            let nextNumber = 1;
            if (counterDoc.exists) {
                nextNumber = ((_b = (_a = counterDoc.data()) === null || _a === void 0 ? void 0 : _a.lastNumber) !== null && _b !== void 0 ? _b : 0) + 1;
            }
            const formattedNumber = `FDR-${nextNumber.toString().padStart(6, "0")}`;
            transaction.update(counterRef, { lastNumber: nextNumber });
            transaction.update(doc.ref, { startupNumber: formattedNumber });
        });
        assignedCount++;
    }
    return (0, helpers_1.success)({ count: assignedCount }, `Successfully assigned numbers to ${assignedCount} startups.`);
});
//# sourceMappingURL=assignStartupNumber.js.map