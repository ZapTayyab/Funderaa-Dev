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
exports.onUserCreated = void 0;
const functions = __importStar(require("firebase-functions/v1"));
const admin = __importStar(require("firebase-admin"));
const db = admin.firestore();
const FieldValue = admin.firestore.FieldValue;
exports.onUserCreated = functions.auth.user().onCreate(async (user) => {
    var _a;
    const { uid, email, displayName } = user;
    functions.logger.info(`New user created: ${uid} (${email})`);
    try {
        // Check if document already exists (Flutter app may have created it)
        const existing = await db.collection("users").doc(uid).get();
        if (existing.exists) {
            functions.logger.info(`User document already exists for ${uid}, skipping`);
            return;
        }
        // Only create if Flutter didn't already create with correct role
        await db.collection("users").doc(uid).set({
            uid,
            email: email !== null && email !== void 0 ? email : "",
            displayName: (_a = displayName !== null && displayName !== void 0 ? displayName : email === null || email === void 0 ? void 0 : email.split("@")[0]) !== null && _a !== void 0 ? _a : "User",
            role: "investor", // fallback only
            isVerified: false,
            createdAt: FieldValue.serverTimestamp(),
            updatedAt: FieldValue.serverTimestamp(),
        });
        functions.logger.info(`User document created for ${uid}`);
    }
    catch (err) {
        functions.logger.error(`Failed to create user document for ${uid}`, err);
    }
});
//# sourceMappingURL=onUserCreated.js.map