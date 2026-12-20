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
exports.updateStartup = void 0;
const functions = __importStar(require("firebase-functions/v1"));
const helpers_1 = require("../utils/helpers");
const validation_1 = require("../utils/validation");
exports.updateStartup = functions.https.onCall(async (data, context) => {
    const uid = (0, helpers_1.requireAuth)(context);
    const input = (0, validation_1.validate)(validation_1.updateStartupSchema, data);
    // Get startup
    const startupRef = helpers_1.db.collection("startups").doc(input.startupId);
    const startupDoc = await startupRef.get();
    if (!startupDoc.exists)
        (0, helpers_1.notFound)("Startup not found");
    const startup = startupDoc.data();
    // Only owner or admin can update
    const role = context.auth.token.role;
    if (startup.founderId !== uid && role !== "admin") {
        (0, helpers_1.forbidden)("Not authorized to update this startup");
    }
    // Build update object — only include provided fields
    const updates = {
        updatedAt: helpers_1.FieldValue.serverTimestamp(),
    };
    if (input.name !== undefined)
        updates.name = input.name;
    if (input.description !== undefined)
        updates.description = input.description;
    if (input.industry !== undefined)
        updates.industry = input.industry;
    if (input.website !== undefined)
        updates.website = input.website;
    if (input.location !== undefined)
        updates.location = input.location;
    if (input.teamSize !== undefined)
        updates.teamSize = input.teamSize;
    await startupRef.update(updates);
    functions.logger.info(`Startup ${input.startupId} updated by ${uid}`);
    return (0, helpers_1.success)({ startupId: input.startupId }, "Startup updated");
});
//# sourceMappingURL=updateStartup.js.map