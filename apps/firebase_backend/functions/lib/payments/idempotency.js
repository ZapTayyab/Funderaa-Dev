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
exports.runIdempotent = runIdempotent;
const admin = __importStar(require("firebase-admin"));
const functions = __importStar(require("firebase-functions/v1"));
const helpers_1 = require("../utils/helpers");
const types_1 = require("./types");
// A "running" marker older than this is considered abandoned (e.g. the
// function crashed or timed out) and may be taken over by a new invocation.
const STALE_RUNNING_MS = 10 * 60 * 1000;
function isStaleRunning(data) {
    const createdAt = data.createdAt;
    if (!createdAt || typeof createdAt.toMillis !== "function")
        return false;
    return Date.now() - createdAt.toMillis() > STALE_RUNNING_MS;
}
async function runIdempotent(params) {
    var _a, _b;
    const key = params.key;
    const docRef = helpers_1.db.collection(types_1.COLLECTIONS.idempotencyKeys).doc(key);
    // Fast path: if already completed, return stored result.
    const existing = await docRef.get();
    if (existing.exists) {
        const data = existing.data();
        if ((data === null || data === void 0 ? void 0 : data.status) === "completed" && data.result !== undefined) {
            return data.result;
        }
        if ((data === null || data === void 0 ? void 0 : data.status) === "running") {
            if (!isStaleRunning(data)) {
                throw new functions.https.HttpsError("resource-exhausted", "Idempotent operation is already in progress.", { errorCode: "idempotency_in_progress" });
            }
        }
        // Note: We allow "failed" attempts (and abandoned "running" attempts)
        // to be retried so that bug fixes can be applied and re-run.
    }
    // Create "running" doc transactionally to prevent concurrent executions.
    await helpers_1.db.runTransaction(async (tx) => {
        const snap = await tx.get(docRef);
        if (snap.exists) {
            const d = snap.data();
            if (d.status === "completed" && d.result !== undefined) {
                return;
            }
            if (d.status === "running" && !isStaleRunning(d)) {
                throw new functions.https.HttpsError("resource-exhausted", "Idempotent operation is already running.");
            }
        }
        const initial = {
            key,
            status: "running",
            createdAt: admin.firestore.FieldValue.serverTimestamp(),
            meta: params.meta,
        };
        tx.set(docRef, initial);
    });
    try {
        const result = await params.handler();
        // Persisting the idempotency record must never fail the actual business
        // operation that already committed. Best-effort only.
        try {
            await docRef.set({
                status: "completed",
                completedAt: admin.firestore.FieldValue.serverTimestamp(),
                result,
                error: admin.firestore.FieldValue.delete(),
            }, { merge: true });
        }
        catch (persistErr) {
            functions.logger.error(`Failed to persist idempotency result for key=${key}`, persistErr);
        }
        return result;
    }
    catch (err) {
        functions.logger.error(`Idempotent handler failed for key=${key}`, err);
        try {
            await docRef.set({
                status: "failed",
                completedAt: admin.firestore.FieldValue.serverTimestamp(),
                error: {
                    message: String((_a = err === null || err === void 0 ? void 0 : err.message) !== null && _a !== void 0 ? _a : err),
                    stack: String((_b = err === null || err === void 0 ? void 0 : err.stack) !== null && _b !== void 0 ? _b : ""),
                },
                result: admin.firestore.FieldValue.delete(),
            }, { merge: true });
        }
        catch (persistErr) {
            functions.logger.error(`Failed to persist idempotency failure for key=${key}`, persistErr);
        }
        throw err;
    }
}
//# sourceMappingURL=idempotency.js.map