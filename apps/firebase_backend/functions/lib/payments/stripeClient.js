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
var __importDefault = (this && this.__importDefault) || function (mod) {
    return (mod && mod.__esModule) ? mod : { "default": mod };
};
Object.defineProperty(exports, "__esModule", { value: true });
exports.stripeWebhookSecret = exports.stripe = void 0;
exports.ensureStripeConfigured = ensureStripeConfigured;
exports.constructStripeEvent = constructStripeEvent;
exports.createPaymentIntent = createPaymentIntent;
exports.retrievePaymentIntent = retrievePaymentIntent;
exports.refundPaymentIntent = refundPaymentIntent;
exports.createTransfer = createTransfer;
const stripe_1 = __importDefault(require("stripe"));
const functions = __importStar(require("firebase-functions/v1"));
const secretKey = process.env.STRIPE_SECRET_KEY;
const webhookSecret = process.env.STRIPE_WEBHOOK_SECRET;
if (!secretKey) {
    functions.logger.warn("Stripe secret key is missing (STRIPE_SECRET_KEY). Stripe calls will fail.");
}
exports.stripe = new stripe_1.default(secretKey || "sk_test_unused", {
    typescript: true,
});
exports.stripeWebhookSecret = webhookSecret;
async function ensureStripeConfigured() {
    if (!secretKey) {
        throw new functions.https.HttpsError("failed-precondition", "Stripe is not configured (STRIPE_SECRET_KEY missing).");
    }
    if (!exports.stripeWebhookSecret) {
        throw new functions.https.HttpsError("failed-precondition", "Stripe webhook is not configured (STRIPE_WEBHOOK_SECRET missing).");
    }
}
function constructStripeEvent(params) {
    var _a;
    const secret = (_a = params.webhookSecretOverride) !== null && _a !== void 0 ? _a : exports.stripeWebhookSecret;
    if (!secret) {
        throw new functions.https.HttpsError("failed-precondition", "Missing STRIPE_WEBHOOK_SECRET.");
    }
    return exports.stripe.webhooks.constructEvent(params.rawBody, params.signature, secret);
}
async function createPaymentIntent(params) {
    return exports.stripe.paymentIntents.create({
        amount: params.amountCents,
        currency: params.currency,
        // Confirmed client-side; server just creates.
        automatic_payment_methods: { enabled: true },
        metadata: params.metadata,
    }, { idempotencyKey: params.idempotencyKey });
}
async function retrievePaymentIntent(paymentIntentId) {
    return exports.stripe.paymentIntents.retrieve(paymentIntentId);
}
async function refundPaymentIntent(params) {
    return exports.stripe.refunds.create({
        payment_intent: params.paymentIntentId,
        amount: params.amountCents,
        reason: params.reason,
    }, { idempotencyKey: params.idempotencyKey });
}
async function createTransfer(params) {
    return exports.stripe.transfers.create({
        amount: params.amountCents,
        currency: params.currency,
        destination: params.destinationAccountId,
        metadata: params.metadata,
    }, { idempotencyKey: params.idempotencyKey });
}
//# sourceMappingURL=stripeClient.js.map