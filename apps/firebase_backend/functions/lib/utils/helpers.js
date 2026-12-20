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
exports.Timestamp = exports.FieldValue = exports.auth = exports.db = void 0;
exports.success = success;
exports.unauthorized = unauthorized;
exports.forbidden = forbidden;
exports.badRequest = badRequest;
exports.notFound = notFound;
exports.requireAuth = requireAuth;
exports.requireRole = requireRole;
exports.requireAnyRole = requireAnyRole;
const functions = __importStar(require("firebase-functions/v1"));
const admin = __importStar(require("firebase-admin"));
function success(data, message = "OK", meta) {
    return meta === undefined
        ? { success: true, data, message }
        : { success: true, data, message, meta };
}
function unauthorized(message = "Unauthorized") {
    throw new functions.https.HttpsError("unauthenticated", message);
}
function forbidden(message = "Forbidden") {
    throw new functions.https.HttpsError("permission-denied", message);
}
function badRequest(message) {
    throw new functions.https.HttpsError("invalid-argument", message);
}
function notFound(message) {
    throw new functions.https.HttpsError("not-found", message);
}
function requireAuth(context) {
    if (!context.auth)
        unauthorized();
    return context.auth.uid;
}
function requireRole(context, role) {
    const uid = requireAuth(context);
    const userRole = context.auth.token.role;
    if (userRole !== role)
        forbidden(`Requires ${role} role`);
    return uid;
}
function requireAnyRole(context, roles) {
    const uid = requireAuth(context);
    const userRole = context.auth.token.role;
    if (!userRole || !roles.includes(userRole)) {
        forbidden(`Requires one of: ${roles.join(", ")}`);
    }
    return uid;
}
exports.db = admin.firestore();
// Never let optional/undefined fields (e.g. ApiResponse.meta) crash Firestore
// writes such as the idempotency result persistence.
exports.db.settings({ ignoreUndefinedProperties: true });
exports.auth = admin.auth();
exports.FieldValue = admin.firestore.FieldValue;
exports.Timestamp = admin.firestore.Timestamp;
//# sourceMappingURL=helpers.js.map