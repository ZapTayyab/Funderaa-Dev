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
exports.generateStructuredData = exports.generateChatCompletion = void 0;
const admin = __importStar(require("firebase-admin"));
const functions = __importStar(require("firebase-functions/v1"));
const axios_1 = __importDefault(require("axios"));
if (!admin.apps.length) {
    admin.initializeApp();
}
const db = admin.firestore();
const groqUrl = 'https://api.groq.com/openai/v1/chat/completions';
const allowedModels = new Set([
    'openai/gpt-oss-20b',
    'openai/gpt-oss-120b',
]);
const allowedEndpoints = new Set([
    'funding_simulator',
    'pitch_generator',
    'diligence_report',
]);
function getApiKey() {
    const apiKey = process.env.GROQ_API_KEY;
    if (!apiKey) {
        throw new functions.https.HttpsError('internal', 'AI service is not configured.');
    }
    return apiKey;
}
async function recordMetric(endpoint, startedAt, tokensUsed, failed) {
    try {
        await db.collection('aiMetrics').add({
            endpoint,
            latency_ms: Date.now() - startedAt,
            tokens_used: tokensUsed,
            error_count: failed ? 1 : 0,
            timestamp: admin.firestore.FieldValue.serverTimestamp(),
        });
    }
    catch (error) {
        console.error('Unable to record AI metric.', error);
    }
}
exports.generateChatCompletion = functions.https.onCall(async (data, context) => {
    var _a, _b, _c, _d, _e, _f, _g;
    if (!context.auth) {
        throw new functions.https.HttpsError('unauthenticated', 'User must be logged in.');
    }
    const messages = data === null || data === void 0 ? void 0 : data.messages;
    if (!Array.isArray(messages) || messages.length === 0 || messages.length > 40) {
        throw new functions.https.HttpsError('invalid-argument', 'Provide between 1 and 40 chat messages.');
    }
    const sanitizedMessages = [];
    let totalLength = 0;
    for (const message of messages) {
        if (!message ||
            !['user', 'assistant'].includes(message.role) ||
            typeof message.content !== 'string' ||
            message.content.trim().length === 0) {
            throw new functions.https.HttpsError('invalid-argument', 'Each chat message must have a user or assistant role and non-empty text.');
        }
        totalLength += message.content.length;
        if (message.content.length > 4000 || totalLength > 12000) {
            throw new functions.https.HttpsError('invalid-argument', 'Chat messages exceed the allowed size.');
        }
        sanitizedMessages.push({
            role: message.role,
            content: message.content,
        });
    }
    const startedAt = Date.now();
    try {
        const response = await axios_1.default.post(groqUrl, {
            model: 'openai/gpt-oss-20b',
            messages: [
                {
                    role: 'system',
                    content: 'You are FundLi, an AI assistant for a platform called Funderaa. Funderaa is a platform connecting startup founders with investors. Provide helpful, concise, and professional advice about startups, investing, pitching, and the platform.',
                },
                ...sanitizedMessages,
            ],
            temperature: 0.7,
        }, {
            headers: {
                Authorization: `Bearer ${getApiKey()}`,
                'Content-Type': 'application/json',
            },
            timeout: 30000,
        });
        const content = (_d = (_c = (_b = (_a = response.data) === null || _a === void 0 ? void 0 : _a.choices) === null || _b === void 0 ? void 0 : _b[0]) === null || _c === void 0 ? void 0 : _c.message) === null || _d === void 0 ? void 0 : _d.content;
        if (typeof content !== 'string') {
            throw new Error('AI provider returned an invalid response.');
        }
        await recordMetric('chat_completion', startedAt, (_g = (_f = (_e = response.data) === null || _e === void 0 ? void 0 : _e.usage) === null || _f === void 0 ? void 0 : _f.total_tokens) !== null && _g !== void 0 ? _g : 0, false);
        return content;
    }
    catch (error) {
        await recordMetric('chat_completion', startedAt, 0, true);
        if (error instanceof functions.https.HttpsError) {
            throw error;
        }
        console.error('AI chat completion failed.');
        throw new functions.https.HttpsError('internal', 'AI request failed. Please try again.');
    }
});
exports.generateStructuredData = functions.https.onCall(async (data, context) => {
    var _a, _b, _c, _d, _e, _f, _g;
    if (!context.auth) {
        throw new functions.https.HttpsError('unauthenticated', 'User must be logged in.');
    }
    const { prompt, model, endpointName } = data !== null && data !== void 0 ? data : {};
    if (typeof prompt !== 'string' ||
        prompt.trim().length === 0 ||
        prompt.length > 20000 ||
        typeof model !== 'string' ||
        !allowedModels.has(model) ||
        typeof endpointName !== 'string' ||
        !allowedEndpoints.has(endpointName)) {
        throw new functions.https.HttpsError('invalid-argument', 'Invalid structured AI request.');
    }
    const startedAt = Date.now();
    try {
        const response = await axios_1.default.post(groqUrl, {
            model,
            messages: [
                {
                    role: 'system',
                    content: 'You are a highly capable AI assistant that only outputs valid JSON. Do not include markdown code blocks in your response, just the raw JSON.',
                },
                { role: 'user', content: prompt },
            ],
            temperature: 0.3,
            response_format: { type: 'json_object' },
        }, {
            headers: {
                Authorization: `Bearer ${getApiKey()}`,
                'Content-Type': 'application/json',
            },
            timeout: 30000,
        });
        const content = (_d = (_c = (_b = (_a = response.data) === null || _a === void 0 ? void 0 : _a.choices) === null || _b === void 0 ? void 0 : _b[0]) === null || _c === void 0 ? void 0 : _c.message) === null || _d === void 0 ? void 0 : _d.content;
        if (typeof content !== 'string') {
            throw new Error('AI provider returned an invalid response.');
        }
        const result = JSON.parse(content);
        if (result === null || Array.isArray(result) || typeof result !== 'object') {
            throw new Error('AI provider returned invalid structured data.');
        }
        await recordMetric(endpointName, startedAt, (_g = (_f = (_e = response.data) === null || _e === void 0 ? void 0 : _e.usage) === null || _f === void 0 ? void 0 : _f.total_tokens) !== null && _g !== void 0 ? _g : 0, false);
        return result;
    }
    catch (error) {
        await recordMetric(endpointName, startedAt, 0, true);
        if (error instanceof functions.https.HttpsError) {
            throw error;
        }
        console.error('Structured AI request failed.');
        throw new functions.https.HttpsError('internal', 'AI request failed. Please try again.');
    }
});
//# sourceMappingURL=groq.js.map