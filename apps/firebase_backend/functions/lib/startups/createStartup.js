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
exports.createStartup = void 0;
const functions = __importStar(require("firebase-functions/v1"));
const uuid_1 = require("uuid");
const helpers_1 = require("../utils/helpers");
const validation_1 = require("../utils/validation");
exports.createStartup = functions.https.onCall(async (data, context) => {
    var _a, _b, _c;
    // 1. Auth check
    const uid = (0, helpers_1.requireAuth)(context);
    // 2. Get user from Firestore — use as source of truth for role
    const userDoc = await helpers_1.db.collection("users").doc(uid).get();
    const userData = userDoc.data();
    const userRole = userData === null || userData === void 0 ? void 0 : userData.role;
    functions.logger.info(`createStartup called by ${uid} with role: ${userRole}`);
    if (userRole !== "entrepreneur") {
        (0, helpers_1.forbidden)(`Only founders can create startups. Your role is: ${userRole !== null && userRole !== void 0 ? userRole : "unknown"}`);
    }
    // 3. Validate input
    const input = (0, validation_1.validate)(validation_1.createStartupSchema, data);
    const founderName = (_a = userData === null || userData === void 0 ? void 0 : userData.displayName) !== null && _a !== void 0 ? _a : "Unknown";
    // 4a. Check for duplicate startup name by same founder
    const existing = await helpers_1.db
        .collection("startups")
        .where("founderId", "==", uid)
        .where("name", "==", input.name)
        .limit(1)
        .get();
    if (!existing.empty) {
        throw new functions.https.HttpsError("already-exists", "You already have a startup with this name");
    }
    // 4b. Fraud Detection System
    const redFlags = [];
    // Check duplicate CNIC
    const existingCNIC = await helpers_1.db.collection("startups")
        .where("founderCNIC", "==", input.founderCNIC)
        .where("status", "!=", "rejected")
        .get();
    if (!existingCNIC.empty) {
        redFlags.push("CNIC_DUPLICATE");
    }
    // Check duplicate Phone
    const existingPhone = await helpers_1.db.collection("startups")
        .where("founderPhone", "==", input.founderPhone)
        .where("founderId", "!=", uid)
        .get();
    if (!existingPhone.empty) {
        redFlags.push("PHONE_DUPLICATE");
    }
    // Funding ask vs team size mismatch
    if (((_b = input.targetAmount) !== null && _b !== void 0 ? _b : 0) > 500000 && input.teamSize < 3) {
        redFlags.push("HIGH_ASK_SMALL_TEAM");
    }
    // Excessive equity
    if (((_c = input.equityOffered) !== null && _c !== void 0 ? _c : 0) > 40) {
        redFlags.push("EXCESSIVE_EQUITY");
    }
    // 5. Create startup document with unique FDR number
    const startupId = (0, uuid_1.v4)();
    await helpers_1.db.runTransaction(async (transaction) => {
        var _a, _b, _c, _d, _e, _f, _g, _h, _j, _k, _l, _m, _o, _p, _q, _r, _s, _t, _u, _v, _w, _x, _y;
        const counterRef = helpers_1.db.collection("_counters").doc("startups");
        const counterDoc = await transaction.get(counterRef);
        let nextNumber = 1;
        if (counterDoc.exists) {
            nextNumber = ((_b = (_a = counterDoc.data()) === null || _a === void 0 ? void 0 : _a.lastNumber) !== null && _b !== void 0 ? _b : 0) + 1;
        }
        const formattedNumber = `FDR-${nextNumber.toString().padStart(6, "0")}`;
        transaction.set(counterRef, { lastNumber: nextNumber }, { merge: true });
        transaction.set(helpers_1.db.collection("startups").doc(startupId), {
            id: startupId,
            startupNumber: formattedNumber,
            founderId: uid,
            founderName,
            name: input.name,
            description: input.description,
            industry: input.industry,
            website: (_c = input.website) !== null && _c !== void 0 ? _c : "",
            location: (_d = input.location) !== null && _d !== void 0 ? _d : "",
            teamSize: input.teamSize,
            logoUrl: null,
            status: "submitted",
            rejectionReason: null,
            // Legal identity
            businessRegNumber: (_e = input.businessRegNumber) !== null && _e !== void 0 ? _e : null,
            countryOfRegistration: (_f = input.countryOfRegistration) !== null && _f !== void 0 ? _f : null,
            yearFounded: (_g = input.yearFounded) !== null && _g !== void 0 ? _g : null,
            businessType: (_h = input.businessType) !== null && _h !== void 0 ? _h : null,
            // Founder verification
            founderLegalName: input.founderLegalName,
            founderCNIC: input.founderCNIC,
            founderLinkedIn: input.founderLinkedIn,
            founderPhone: input.founderPhone,
            // Startup credibility
            currentStage: (_j = input.currentStage) !== null && _j !== void 0 ? _j : null,
            monthlyRevenue: (_k = input.monthlyRevenue) !== null && _k !== void 0 ? _k : null,
            customerCount: (_l = input.customerCount) !== null && _l !== void 0 ? _l : null,
            previousFunding: (_m = input.previousFunding) !== null && _m !== void 0 ? _m : null,
            teamFullTime: (_o = input.teamFullTime) !== null && _o !== void 0 ? _o : null,
            teamPartTime: (_p = input.teamPartTime) !== null && _p !== void 0 ? _p : null,
            // Financial
            targetAmount: (_q = input.targetAmount) !== null && _q !== void 0 ? _q : null,
            equityOffered: (_r = input.equityOffered) !== null && _r !== void 0 ? _r : null,
            useOfFunds: (_s = input.useOfFunds) !== null && _s !== void 0 ? _s : null,
            projectedRevenue: (_t = input.projectedRevenue) !== null && _t !== void 0 ? _t : null,
            burnRate: (_u = input.burnRate) !== null && _u !== void 0 ? _u : null,
            // Documents (empty map initially)
            documents: {},
            documentsVerified: false,
            // Fraud detection
            riskFlags: redFlags,
            riskScore: redFlags.length,
            ipAddress: (_w = (_v = context.rawRequest) === null || _v === void 0 ? void 0 : _v.ip) !== null && _w !== void 0 ? _w : null,
            // Legal declarations
            declarationSignature: input.declarationSignature,
            declarationTimestamp: helpers_1.FieldValue.serverTimestamp(),
            declarationIpAddress: (_y = (_x = context.rawRequest) === null || _x === void 0 ? void 0 : _x.ip) !== null && _y !== void 0 ? _y : null,
            // Admin notes
            adminNotes: null,
            conditionalRequirements: [],
            createdAt: helpers_1.FieldValue.serverTimestamp(),
            updatedAt: helpers_1.FieldValue.serverTimestamp(),
        });
    });
    functions.logger.info(`Startup ${startupId} created by ${uid}`);
    return (0, helpers_1.success)({ startupId }, "Startup submitted for review");
});
//# sourceMappingURL=createStartup.js.map