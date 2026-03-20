import * as admin from "firebase-admin";

admin.initializeApp();

export { createStartup } from "./startups/createStartup";
export { updateStartup } from "./startups/updateStartup";
export { moderateStartup } from "./startups/moderateStartup";
export { createFundingRound } from "./rounds/createFundingRound";
export { makeInvestment } from "./investments/makeInvestment";
export { getPlatformMetrics } from "./admin/getPlatformMetrics";
export { healthCheck } from "./utils/healthCheck";

// onUserCreated removed — Flutter handles user doc creation
// with correct role during registration