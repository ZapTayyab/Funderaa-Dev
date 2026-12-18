import * as functions from 'firebase-functions/v1';
import * as admin from 'firebase-admin';
import axios from 'axios';

if (!admin.apps.length) {
  admin.initializeApp();
}

const db = admin.firestore();

export const generateInvestorUpdate = functions.https.onCall(async (data, context) => {
  if (!context.auth) {
    throw new functions.https.HttpsError('unauthenticated', 'User must be logged in.');
  }

  const { startupName, startupMetrics, investorName, investmentAmount, investmentDate, updateType } = data;
  const apiKey = process.env.GROQ_API_KEY;

  if (!apiKey) {
    throw new functions.https.HttpsError('internal', 'Missing Groq API Key configuration.');
  }

  const prompt = `
You are a startup communications expert. Write a personalized investor update:
Startup: ${startupName}
Metrics: ${JSON.stringify(startupMetrics)}
Investor: ${investorName}, invested ${investmentAmount} ETH on ${investmentDate}
Update Type: ${updateType}

Write:
1. Email subject (max 10 words)
2. Full body (200-300 words, professional but engaging)
3. Tone description
4. Next steps for the investor

Format exactly as JSON:
{
  "subject": "string",
  "body": "string",
  "tone": "string",
  "next_steps": ["string"]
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
        temperature: 0.5,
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
      endpoint: 'investor_update',
      latency_ms: response.headers['request-duration'] || 0,
      tokens_used: response.data.usage.total_tokens,
      error_count: 0,
      timestamp: admin.firestore.FieldValue.serverTimestamp()
    });

    return result;
  } catch (error: any) {
    await db.collection('aiMetrics').add({
      endpoint: 'investor_update',
      latency_ms: 0,
      tokens_used: 0,
      error_count: 1,
      timestamp: admin.firestore.FieldValue.serverTimestamp()
    });
    throw new functions.https.HttpsError('internal', `Groq API Error: ${error.message}`);
  }
});
