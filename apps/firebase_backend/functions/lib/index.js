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
exports.generateStructuredData = exports.generateChatCompletion = exports.assessFraudRisk = exports.generateInvestorUpdate = exports.generateStartupMatch = exports.initiateDistribution = exports.saveBlockchainTxHash = exports.initializeManualInvestment = exports.updatePaymentCredentials = exports.getPaymentCredentials = exports.releaseFundsToStartup = exports.reviewPaymentSubmission = exports.submitPaymentProof = exports.stripeWebhook = exports.refundRound = exports.releaseFunds = exports.confirmInvestment = exports.createPaymentIntent = exports.healthCheck = exports.getPlatformMetrics = exports.makeInvestment = exports.getRoundInvestors = exports.createFundingRound = exports.assignStartupNumber = exports.moderateStartup = exports.updateStartup = exports.createStartup = void 0;
const admin = __importStar(require("firebase-admin"));
admin.initializeApp();
var createStartup_1 = require("./startups/createStartup");
Object.defineProperty(exports, "createStartup", { enumerable: true, get: function () { return createStartup_1.createStartup; } });
var updateStartup_1 = require("./startups/updateStartup");
Object.defineProperty(exports, "updateStartup", { enumerable: true, get: function () { return updateStartup_1.updateStartup; } });
var moderateStartup_1 = require("./startups/moderateStartup");
Object.defineProperty(exports, "moderateStartup", { enumerable: true, get: function () { return moderateStartup_1.moderateStartup; } });
var assignStartupNumber_1 = require("./startups/assignStartupNumber");
Object.defineProperty(exports, "assignStartupNumber", { enumerable: true, get: function () { return assignStartupNumber_1.assignStartupNumber; } });
var createFundingRound_1 = require("./rounds/createFundingRound");
Object.defineProperty(exports, "createFundingRound", { enumerable: true, get: function () { return createFundingRound_1.createFundingRound; } });
var getRoundInvestors_1 = require("./rounds/getRoundInvestors");
Object.defineProperty(exports, "getRoundInvestors", { enumerable: true, get: function () { return getRoundInvestors_1.getRoundInvestors; } });
var makeInvestment_1 = require("./investments/makeInvestment");
Object.defineProperty(exports, "makeInvestment", { enumerable: true, get: function () { return makeInvestment_1.makeInvestment; } });
var getPlatformMetrics_1 = require("./admin/getPlatformMetrics");
Object.defineProperty(exports, "getPlatformMetrics", { enumerable: true, get: function () { return getPlatformMetrics_1.getPlatformMetrics; } });
var healthCheck_1 = require("./utils/healthCheck");
Object.defineProperty(exports, "healthCheck", { enumerable: true, get: function () { return healthCheck_1.healthCheck; } });
var createPaymentIntent_1 = require("./payments/createPaymentIntent");
Object.defineProperty(exports, "createPaymentIntent", { enumerable: true, get: function () { return createPaymentIntent_1.createPaymentIntent; } });
var confirmInvestment_1 = require("./payments/confirmInvestment");
Object.defineProperty(exports, "confirmInvestment", { enumerable: true, get: function () { return confirmInvestment_1.confirmInvestment; } });
var releaseFunds_1 = require("./payments/releaseFunds");
Object.defineProperty(exports, "releaseFunds", { enumerable: true, get: function () { return releaseFunds_1.releaseFunds; } });
var refundRound_1 = require("./payments/refundRound");
Object.defineProperty(exports, "refundRound", { enumerable: true, get: function () { return refundRound_1.refundRound; } });
var stripeWebhook_1 = require("./payments/stripeWebhook");
Object.defineProperty(exports, "stripeWebhook", { enumerable: true, get: function () { return stripeWebhook_1.stripeWebhook; } });
var manualPayments_1 = require("./payments/manualPayments");
Object.defineProperty(exports, "submitPaymentProof", { enumerable: true, get: function () { return manualPayments_1.submitPaymentProof; } });
Object.defineProperty(exports, "reviewPaymentSubmission", { enumerable: true, get: function () { return manualPayments_1.reviewPaymentSubmission; } });
Object.defineProperty(exports, "releaseFundsToStartup", { enumerable: true, get: function () { return manualPayments_1.releaseFundsToStartup; } });
Object.defineProperty(exports, "getPaymentCredentials", { enumerable: true, get: function () { return manualPayments_1.getPaymentCredentials; } });
Object.defineProperty(exports, "updatePaymentCredentials", { enumerable: true, get: function () { return manualPayments_1.updatePaymentCredentials; } });
Object.defineProperty(exports, "initializeManualInvestment", { enumerable: true, get: function () { return manualPayments_1.initializeManualInvestment; } });
Object.defineProperty(exports, "saveBlockchainTxHash", { enumerable: true, get: function () { return manualPayments_1.saveBlockchainTxHash; } });
// onUserCreated removed — Flutter handles user doc creation
// with correct role during registration
// Profit Distribution
var distributions_1 = require("./distributions/distributions");
Object.defineProperty(exports, "initiateDistribution", { enumerable: true, get: function () { return distributions_1.initiateDistribution; } });
// AI Core Features
var matching_ai_1 = require("./ai/matching_ai");
Object.defineProperty(exports, "generateStartupMatch", { enumerable: true, get: function () { return matching_ai_1.generateStartupMatch; } });
var update_ai_1 = require("./ai/update_ai");
Object.defineProperty(exports, "generateInvestorUpdate", { enumerable: true, get: function () { return update_ai_1.generateInvestorUpdate; } });
var fraud_ai_1 = require("./ai/fraud_ai");
Object.defineProperty(exports, "assessFraudRisk", { enumerable: true, get: function () { return fraud_ai_1.assessFraudRisk; } });
var groq_1 = require("./ai/groq");
Object.defineProperty(exports, "generateChatCompletion", { enumerable: true, get: function () { return groq_1.generateChatCompletion; } });
Object.defineProperty(exports, "generateStructuredData", { enumerable: true, get: function () { return groq_1.generateStructuredData; } });
//# sourceMappingURL=index.js.map