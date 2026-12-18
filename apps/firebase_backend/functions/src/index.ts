import * as admin from "firebase-admin";

admin.initializeApp();

export { createStartup } from "./startups/createStartup";
export { updateStartup } from "./startups/updateStartup";
export { moderateStartup } from "./startups/moderateStartup";
export { assignStartupNumber } from "./startups/assignStartupNumber";
export { createFundingRound } from "./rounds/createFundingRound";
export { getRoundInvestors } from "./rounds/getRoundInvestors";
export { makeInvestment } from "./investments/makeInvestment";
export { getPlatformMetrics } from "./admin/getPlatformMetrics";
export { healthCheck } from "./utils/healthCheck";

export { createPaymentIntent } from "./payments/createPaymentIntent";
export { confirmInvestment } from "./payments/confirmInvestment";
export { releaseFunds } from "./payments/releaseFunds";
export { refundRound } from "./payments/refundRound";
export { stripeWebhook } from "./payments/stripeWebhook";

export {
  submitPaymentProof,
  reviewPaymentSubmission,
  releaseFundsToStartup,
  getPaymentCredentials,
  updatePaymentCredentials,
  initializeManualInvestment,
  saveBlockchainTxHash,
} from "./payments/manualPayments";

// onUserCreated removed — Flutter handles user doc creation
// with correct role during registration

// Profit Distribution
export { initiateDistribution } from "./distributions/distributions";

// AI Core Features
export { generateStartupMatch } from "./ai/matching_ai";
export { generateInvestorUpdate } from "./ai/update_ai";
export { assessFraudRisk } from "./ai/fraud_ai";
export { generateChatCompletion, generateStructuredData } from "./ai/groq";