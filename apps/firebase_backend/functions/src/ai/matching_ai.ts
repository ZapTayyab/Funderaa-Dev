import * as functions from 'firebase-functions/v1';
import * as admin from 'firebase-admin';
import axios from 'axios';

// Initialize admin if not already initialized
if (!admin.apps.length) {
  admin.initializeApp();
}

const db = admin.firestore();

export const generateStartupMatch = functions.https.onCall(async (data, context) => {
  // 1. App Check & Auth verification
  if (!context.auth) {
    throw new functions.https.HttpsError('unauthenticated', 'User must be logged in.');
  }

  const { investorPreferences, startupData } = data;
  const apiKey = process.env.GROQ_API_KEY;

  if (!apiKey) {
    throw new functions.https.HttpsError('internal', 'Missing Groq API Key configuration.');
  }

  const prompt = `
You are a matching expert.
Investor prefers: ${JSON.stringify(investorPreferences)}
Startup: ${JSON.stringify(startupData)}

Generate a 1-sentence reasoning for why this startup matches the investor.
Format exactly as JSON:
{
  "reasoning": "string"
}
`;

  try {
    const response = await axios.post(
      'https://api.groq.com/openai/v1/chat/completions',
      {
        model: 'openai/gpt-oss-20b',
        messages: [
          { role: 'system', content: 'Output valid JSON only.' },
          { role: 'user', content: prompt }
        ],
        temperature: 0.3,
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
    
    // Log metrics
    await db.collection('aiMetrics').add({
      endpoint: 'matching_engine',
      latency_ms: response.headers['request-duration'] || 0, // Approx
      tokens_used: response.data.usage.total_tokens,
      error_count: 0,
      timestamp: admin.firestore.FieldValue.serverTimestamp()
    });

    return result;
  } catch (error: any) {
    await db.collection('aiMetrics').add({
      endpoint: 'matching_engine',
      latency_ms: 0,
      tokens_used: 0,
      error_count: 1,
      timestamp: admin.firestore.FieldValue.serverTimestamp()
    });
    throw new functions.https.HttpsError('internal', `Groq API Error: ${error.message}`);
  }
});
