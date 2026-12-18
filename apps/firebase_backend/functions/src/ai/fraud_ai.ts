import * as functions from 'firebase-functions/v1';
import * as admin from 'firebase-admin';
import axios from 'axios';

if (!admin.apps.length) {
  admin.initializeApp();
}

const db = admin.firestore();

export const assessFraudRisk = functions.https.onCall(async (data, context) => {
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
    const response = await axios.post(
      'https://api.groq.com/openai/v1/chat/completions',
      {
        model: 'openai/gpt-oss-120b', // Larger model for advanced fraud detection
        messages: [
          { role: 'system', content: 'Output valid JSON only.' },
          { role: 'user', content: prompt }
        ],
        temperature: 0.1,
        response_format: { type: "json_object" }
      },
      {
        headers: {
          'Authorization': `Bearer ${apiKey}`,
          'Content-Type': 'application/json'
        }
      }
    );

    const result = JSON.parse(response.data.choices[0].message.content);

    await db.collection('aiMetrics').add({
      endpoint: 'fraud_detection',
      latency_ms: response.headers['request-duration'] || 0,
      tokens_used: response.data.usage.total_tokens,
      error_count: 0,
      timestamp: admin.firestore.FieldValue.serverTimestamp()
    });

    return result;
  } catch (error: any) {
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
