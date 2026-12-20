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
exports.assessFraudRisk = void 0;
const functions = __importStar(require("firebase-functions/v1"));
const admin = __importStar(require("firebase-admin"));
const axios_1 = __importDefault(require("axios"));
if (!admin.apps.length) {
    admin.initializeApp();
}
const db = admin.firestore();
exports.assessFraudRisk = functions.https.onCall(async (data, context) => {
    if (!context.auth) {
        throw new functions.https.HttpsError('unauthenticated', 'User must be logged in.');
    }
    // Optional: Check if user is admin
    // if (!context.auth.token.admin) throw new functions.https.HttpsError('permission-denied', 'Admins only.');
    const { businessDescription, financialMetrics, idOcrText } = data;
    const apiKey = process.env.GROQ_API_KEY;
    if (!apiKey) {
        throw new functions.https.HttpsError('internal', 'Missing Groq API Key configuration.');
    }
    const prompt = `
You are a fraud detection expert. Analyze this startup for red flags:
Business Description: ${businessDescription}
Financial Metrics: ${JSON.stringify(financialMetrics)}
ID Documents (OCR): ${idOcrText}

Detect:
1. Inconsistent claims (e.g., '1M users' but no marketing budget)
2. Plausibility issues (metrics too high for industry)
3. ID forgery hints (from OCR text)

Output:
1. Risk score (0-100)
2. Flags array (specific detected issues)
3. Confidence (0-100%)
4. Recommendation: Approve/Review Manually/Reject

Format exactly as JSON:
{
  "risk_score": number,
  "flags": ["string"],
  "confidence": number,
  "recommendation": "Approve" | "Review Manually" | "Reject"
}
`;
    try {
        const response = await axios_1.default.post('https://api.groq.com/openai/v1/chat/completions', {
            model: 'openai/gpt-oss-120b', // Larger model for advanced fraud detection
            messages: [
                { role: 'system', content: 'Output valid JSON only.' },
                { role: 'user', content: prompt }
            ],
            temperature: 0.1,
            response_format: { type: "json_object" }
        }, {
            headers: {
                'Authorization': `Bearer ${apiKey}`,
                'Content-Type': 'application/json'
            }
        });
        const result = JSON.parse(response.data.choices[0].message.content);
        await db.collection('aiMetrics').add({
            endpoint: 'fraud_detection',
            latency_ms: response.headers['request-duration'] || 0,
            tokens_used: response.data.usage.total_tokens,
            error_count: 0,
            timestamp: admin.firestore.FieldValue.serverTimestamp()
        });
        return result;
    }
    catch (error) {
        await db.collection('aiMetrics').add({
            endpoint: 'fraud_detection',
            latency_ms: 0,
            tokens_used: 0,
            error_count: 1,
            timestamp: admin.firestore.FieldValue.serverTimestamp()
        });
        throw new functions.https.HttpsError('internal', `Groq API Error: ${error.message}`);
    }
});
//# sourceMappingURL=fraud_ai.js.map