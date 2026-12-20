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
exports.moderateStartup = void 0;
const functions = __importStar(require("firebase-functions/v1"));
const uuid_1 = require("uuid");
const helpers_1 = require("../utils/helpers");
const validation_1 = require("../utils/validation");
exports.moderateStartup = functions.https.onCall(async (data, context) => {
    var _a, _b, _c;
    const uid = (0, helpers_1.requireAuth)(context);
    // Admin check — check custom claim and Firestore role
    const claimRole = context.auth.token.role;
    let isAdmin = claimRole === "admin";
    if (!isAdmin) {
        const userDoc = await helpers_1.db.collection("users").doc(uid).get();
        isAdmin = ((_a = userDoc.data()) === null || _a === void 0 ? void 0 : _a.role) === "admin";
    }
    if (!isAdmin)
        (0, helpers_1.forbidden)("Admin access required");
    const input = (0, validation_1.validate)(validation_1.moderateStartupSchema, data);
    // Get startup
    const startupRef = helpers_1.db.collection("startups").doc(input.startupId);
    const startupDoc = await startupRef.get();
    if (!startupDoc.exists)
        (0, helpers_1.notFound)("Startup not found");
    const startup = startupDoc.data();
    const previousStatus = startup.status;
    // Map action to status
    const newStatus = input.action === "approve"
        ? "approved"
        : input.action === "reject"
            ? "rejected"
            : "suspended";
    // Update startup
    await startupRef.update({
        status: newStatus,
        rejectionReason: input.action === "reject" ? ((_b = input.note) !== null && _b !== void 0 ? _b : null) : null,
        updatedAt: helpers_1.FieldValue.serverTimestamp(),
    });
    // Write audit log — immutable
    const logId = (0, uuid_1.v4)();
    await helpers_1.db.collection("adminActionLogs").doc(logId).set({
        id: logId,
        adminId: uid,
        targetType: "startup",
        targetId: input.startupId,
        action: input.action,
        previousStatus,
        newStatus,
        note: (_c = input.note) !== null && _c !== void 0 ? _c : null,
        createdAt: helpers_1.FieldValue.serverTimestamp(),
    });
    functions.logger.info(`Startup ${input.startupId} ${input.action}d by admin ${uid}`);
    return (0, helpers_1.success)({ startupId: input.startupId, newStatus }, `Startup ${input.action}d successfully`);
});
//# sourceMappingURL=moderateStartup.js.map