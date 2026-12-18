import * as admin from 'firebase-admin';
import * as functions from 'firebase-functions/v1';
import axios from 'axios';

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

function getApiKey(): string {
  const apiKey = process.env.GROQ_API_KEY;
  if (!apiKey) {
    throw new functions.https.HttpsError(
      'internal',
      'AI service is not configured.',
    );
  }
  return apiKey;
}

async function recordMetric(
  endpoint: string,
  startedAt: number,
  tokensUsed: number,
  failed: boolean,
): Promise<void> {
  try {
    await db.collection('aiMetrics').add({
      endpoint,
      latency_ms: Date.now() - startedAt,
      tokens_used: tokensUsed,
      error_count: failed ? 1 : 0,
      timestamp: admin.firestore.FieldValue.serverTimestamp(),
    });
  } catch (error) {
    console.error('Unable to record AI metric.', error);
  }
}

export const generateChatCompletion = functions.https.onCall(
  async (data, context) => {
    if (!context.auth) {
      throw new functions.https.HttpsError(
        'unauthenticated',
        'User must be logged in.',
      );
    }

    const messages = data?.messages;
    if (!Array.isArray(messages) || messages.length === 0 || messages.length > 40) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        'Provide between 1 and 40 chat messages.',
      );
    }

    const sanitizedMessages: Array<{ role: string; content: string }> = [];
    let totalLength = 0;
    for (const message of messages) {
      if (
        !message ||
        !['user', 'assistant'].includes(message.role) ||
        typeof message.content !== 'string' ||
        message.content.trim().length === 0
      ) {
        throw new functions.https.HttpsError(
          'invalid-argument',
          'Each chat message must have a user or assistant role and non-empty text.',
        );
      }

      totalLength += message.content.length;
      if (message.content.length > 4000 || totalLength > 12000) {
        throw new functions.https.HttpsError(
          'invalid-argument',
          'Chat messages exceed the allowed size.',
        );
      }
      sanitizedMessages.push({
        role: message.role,
        content: message.content,
      });
    }

    const startedAt = Date.now();
    try {
      const response = await axios.post(
        groqUrl,
        {
          model: 'openai/gpt-oss-20b',
          messages: [
            {
              role: 'system',
              content:
                'You are FundLi, an AI assistant for a platform called Funderaa. Funderaa is a platform connecting startup founders with investors. Provide helpful, concise, and professional advice about startups, investing, pitching, and the platform.',
            },
            ...sanitizedMessages,
          ],
          temperature: 0.7,
        },
        {
          headers: {
            Authorization: `Bearer ${getApiKey()}`,
            'Content-Type': 'application/json',
          },
          timeout: 30000,
        },
      );

      const content = response.data?.choices?.[0]?.message?.content;
      if (typeof content !== 'string') {
        throw new Error('AI provider returned an invalid response.');
      }

      await recordMetric(
        'chat_completion',
        startedAt,
        response.data?.usage?.total_tokens ?? 0,
        false,
      );
      return content;
    } catch (error) {
      await recordMetric('chat_completion', startedAt, 0, true);
      if (error instanceof functions.https.HttpsError) {
        throw error;
      }
      console.error('AI chat completion failed.');
      throw new functions.https.HttpsError(
        'internal',
        'AI request failed. Please try again.',
      );
    }
  },
);

export const generateStructuredData = functions.https.onCall(
  async (data, context) => {
    if (!context.auth) {
      throw new functions.https.HttpsError(
        'unauthenticated',
        'User must be logged in.',
      );
    }

    const { prompt, model, endpointName } = data ?? {};
    if (
      typeof prompt !== 'string' ||
      prompt.trim().length === 0 ||
      prompt.length > 20000 ||
      typeof model !== 'string' ||
      !allowedModels.has(model) ||
      typeof endpointName !== 'string' ||
      !allowedEndpoints.has(endpointName)
    ) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        'Invalid structured AI request.',
      );
    }

    const startedAt = Date.now();
    try {
      const response = await axios.post(
        groqUrl,
        {
          model,
          messages: [
            {
              role: 'system',
              content:
                'You are a highly capable AI assistant that only outputs valid JSON. Do not include markdown code blocks in your response, just the raw JSON.',
            },
            { role: 'user', content: prompt },
          ],
          temperature: 0.3,
          response_format: { type: 'json_object' },
        },
        {
          headers: {
            Authorization: `Bearer ${getApiKey()}`,
            'Content-Type': 'application/json',
          },
          timeout: 30000,
        },
      );

      const content = response.data?.choices?.[0]?.message?.content;
      if (typeof content !== 'string') {
        throw new Error('AI provider returned an invalid response.');
      }
      const result = JSON.parse(content);
      if (result === null || Array.isArray(result) || typeof result !== 'object') {
        throw new Error('AI provider returned invalid structured data.');
      }

      await recordMetric(
        endpointName,
        startedAt,
        response.data?.usage?.total_tokens ?? 0,
        false,
      );
      return result;
    } catch (error) {
      await recordMetric(endpointName, startedAt, 0, true);
      if (error instanceof functions.https.HttpsError) {
        throw error;
      }
      console.error('Structured AI request failed.');
      throw new functions.https.HttpsError(
        'internal',
        'AI request failed. Please try again.',
      );
    }
  },
);
