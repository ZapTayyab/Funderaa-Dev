import crypto from 'node:crypto';
import { FieldValue, type Firestore } from 'firebase-admin/firestore';
import {
  getSafepayConfig,
  isValidAmountPkr,
  isValidEmail,
  isValidId,
} from './_lib/config.ts';
import { getAdminDb } from './_lib/firebaseAdmin.ts';
import { verifySafepaySignature } from './_lib/webhookVerify.ts';

const HANDLED_EVENTS = new Set([
  'payment:created',
  'payment.succeeded',
  'payment.completed',
]);

interface SafepayWebhookPayload {
  type?: string;
  event_type?: string;
  data?: {
    token?: string;
    tracker?: string | { token?: string };
    amount?: number;
    currency?: string;
    metadata?: {
      roundId?: string;
      startupId?: string;
      userId?: string;
      investorEmail?: string;
      amountPkr?: number | string;
    };
  };
  tracker?: string;
  metadata?: {
    roundId?: string;
    startupId?: string;
    userId?: string;
    investorEmail?: string;
    amountPkr?: number | string;
  };
}

export interface WebhookSuccess {
  ok: true;
  ignored?: boolean;
  idempotent?: boolean;
  investmentId?: string;
  trackerToken?: string;
  eventType?: string;
}

interface MinimalRequest {
  method?: string;
  headers?: Record<string, string | string[] | undefined>;
  body?: unknown;
  rawBody?: string | Buffer;
}

interface MinimalResponse {
  status: (code: number) => MinimalResponse;
  json: (payload: unknown) => void;
  setHeader?: (name: string, value: string) => void;
}

function getHeader(
  headers: Record<string, string | string[] | undefined> | undefined,
  name: string,
): string | undefined {
  if (!headers) return undefined;
  const target = name.toLowerCase();
  for (const [key, value] of Object.entries(headers)) {
    if (key.toLowerCase() === target) {
      return Array.isArray(value) ? value[0] : value;
    }
  }
  return undefined;
}

function computeAuditHash(input: {
  investmentId: string;
  roundId: string;
  startupId: string;
  userId: string;
  trackerToken: string;
  amountPkr: number;
  eventType: string;
}): string {
  const canonical = [
    input.investmentId,
    input.roundId,
    input.startupId,
    input.userId,
    input.trackerToken,
    String(input.amountPkr),
    input.eventType,
    'safepay',
  ].join('|');
  return crypto.createHash('sha256').update(canonical, 'utf8').digest('hex');
}

function extractWebhookDetails(payload: SafepayWebhookPayload):
  | {
      ok: true;
      eventType: string;
      trackerToken: string;
      roundId: string;
      startupId: string;
      userId: string;
      investorEmail: string;
      amountPkr: number;
    }
  | { ok: false; ignored?: boolean; error: string } {
  const eventType = String(payload.type || payload.event_type || '').trim();
  if (!HANDLED_EVENTS.has(eventType)) {
    return { ok: false, ignored: true, error: `Ignored event type: ${eventType || 'unknown'}` };
  }

  const data = payload.data ?? {};
  const metadata = data.metadata ?? payload.metadata ?? {};
  const rawTracker =
    typeof data.tracker === 'string'
      ? data.tracker
      : data.tracker?.token || data.token || payload.tracker || '';

  const roundId = metadata.roundId;
  const startupId = metadata.startupId;
  const userId = metadata.userId;
  const investorEmail = metadata.investorEmail;

  const rawAmountPkr =
    metadata.amountPkr !== undefined
      ? Number(metadata.amountPkr)
      : typeof data.amount === 'number'
        ? data.amount / 100
        : NaN;

  if (!isValidId(rawTracker)) {
    return { ok: false, error: 'Webhook missing valid Safepay trackerToken.' };
  }
  if (!isValidId(roundId) || !isValidId(startupId) || !isValidId(userId)) {
    return { ok: false, error: 'Webhook missing valid roundId, startupId, or userId metadata.' };
  }
  if (!isValidEmail(investorEmail)) {
    return { ok: false, error: 'Webhook missing valid investorEmail metadata.' };
  }
  if (!isValidAmountPkr(rawAmountPkr)) {
    return { ok: false, error: 'Webhook amountPkr is outside permitted bounds.' };
  }

  return {
    ok: true,
    eventType,
    trackerToken: rawTracker,
    roundId,
    startupId,
    userId,
    investorEmail: investorEmail.trim().toLowerCase(),
    amountPkr: Math.round(rawAmountPkr),
  };
}

/**
 * Pure framework-agnostic webhook processor performing HMAC-SHA256 verification
 * and atomic idempotent Firestore updates via Firebase Admin SDK.
 */
export async function handleSafepayWebhook(params: {
  rawBody: string | Buffer;
  signatureHeader: string | undefined;
  timestampHeader?: string | undefined;
  webhookSecret?: string;
  db?: Firestore | null;
}): Promise<{ status: number; body: WebhookSuccess | { error: string; code?: string } }> {
  const secret =
    params.webhookSecret !== undefined
      ? params.webhookSecret
      : getSafepayConfig(process.env).webhookSecret;

  const verification = verifySafepaySignature({
    rawBody: params.rawBody,
    signatureHeader: params.signatureHeader,
    timestampHeader: params.timestampHeader,
    webhookSecret: secret,
  });

  if (!verification.valid) {
    const isMissingConfig = verification.reason?.includes('not configured');
    return {
      status: isMissingConfig ? 503 : 401,
      body: {
        error: verification.reason || 'Webhook signature verification failed.',
        code: isMissingConfig ? 'WEBHOOK_SECRET_MISSING' : 'INVALID_SIGNATURE',
      },
    };
  }

  let payload: SafepayWebhookPayload;
  try {
    const rawText = Buffer.isBuffer(params.rawBody) ? params.rawBody.toString('utf8') : params.rawBody;
    payload = JSON.parse(rawText) as SafepayWebhookPayload;
  } catch {
    return {
      status: 400,
      body: { error: 'Invalid JSON webhook body.', code: 'INVALID_JSON' },
    };
  }

  const parsed = extractWebhookDetails(payload);
  if (!parsed.ok) {
    if (parsed.ignored) {
      return {
        status: 200,
        body: { ok: true, ignored: true, eventType: payload.type || payload.event_type },
      };
    }
    return {
      status: 400,
      body: { error: parsed.error, code: 'INVALID_PAYLOAD' },
    };
  }

  const db = params.db !== undefined ? params.db : getAdminDb();
  if (!db) {
    return {
      status: 503,
      body: {
        error:
          'Firebase Admin credentials are not configured. Set FIREBASE_SERVICE_ACCOUNT_JSON on your serverless host to persist verified webhook updates.',
        code: 'FIREBASE_ADMIN_NOT_CONFIGURED',
      },
    };
  }

  const investmentId = `sp_${parsed.trackerToken}`;
  const investmentRef = db.collection('investments').doc(investmentId);
  const roundRef = db.collection('fundingRounds').doc(parsed.roundId);
  const auditRef = db.collection('investmentAudits').doc(investmentId);

  const payloadHash = computeAuditHash({
    investmentId,
    roundId: parsed.roundId,
    startupId: parsed.startupId,
    userId: parsed.userId,
    trackerToken: parsed.trackerToken,
    amountPkr: parsed.amountPkr,
    eventType: parsed.eventType,
  });

  try {
    const txOutcome = await db.runTransaction(async (tx) => {
      const existingInv = await tx.get(investmentRef);
      if (existingInv.exists) {
        const existingData = existingInv.data();
        if (existingData?.status === 'in_escrow' || existingData?.status === 'confirmed') {
          return { idempotent: true };
        }
      }

      const roundSnap = await tx.get(roundRef);
      if (!roundSnap.exists) {
        throw new Error(`ROUND_NOT_FOUND:${parsed.roundId}`);
      }

      const nowTs = FieldValue.serverTimestamp();

      tx.set(
        investmentRef,
        {
          id: investmentId,
          userId: parsed.userId,
          investorEmail: parsed.investorEmail,
          startupId: parsed.startupId,
          roundId: parsed.roundId,
          amountPkr: parsed.amountPkr,
          status: 'in_escrow',
          paymentRail: 'safepay',
          trackerToken: parsed.trackerToken,
          verifiedAt: nowTs,
          updatedAt: nowTs,
        },
        { merge: true },
      );

      tx.update(roundRef, {
        raisedAmount: FieldValue.increment(parsed.amountPkr),
        investorCount: FieldValue.increment(1),
        updatedAt: nowTs,
      });

      tx.set(
        auditRef,
        {
          investmentId,
          roundId: parsed.roundId,
          startupId: parsed.startupId,
          userId: parsed.userId,
          paymentRail: 'safepay',
          trackerToken: parsed.trackerToken,
          amountPkr: parsed.amountPkr,
          eventType: parsed.eventType,
          payloadHash,
          status: 'pending_on_chain',
          verifiedAt: nowTs,
        },
        { merge: true },
      );

      return { idempotent: false };
    });

    return {
      status: 200,
      body: {
        ok: true,
        idempotent: txOutcome.idempotent,
        investmentId,
        trackerToken: parsed.trackerToken,
        eventType: parsed.eventType,
      },
    };
  } catch (err) {
    if (err instanceof Error && err.message.startsWith('ROUND_NOT_FOUND:')) {
      return {
        status: 404,
        body: { error: 'Target funding round does not exist.', code: 'ROUND_NOT_FOUND' },
      };
    }
    return {
      status: 500,
      body: { error: 'Failed to persist verified webhook update.', code: 'TRANSACTION_FAILED' },
    };
  }
}

/**
 * Default Vercel / Express / Node serverless handler for POST /api/safepay/webhook
 */
export default async function handler(req: MinimalRequest, res: MinimalResponse): Promise<void> {
  if (req.method !== 'POST') {
    res.setHeader?.('Allow', 'POST');
    res.status(405).json({ error: 'Method not allowed. Use POST.' });
    return;
  }

  let rawBody: string | Buffer;
  if (req.rawBody !== undefined) {
    rawBody = req.rawBody;
  } else if (Buffer.isBuffer(req.body)) {
    rawBody = req.body;
  } else if (typeof req.body === 'string') {
    rawBody = req.body;
  } else {
    rawBody = JSON.stringify(req.body ?? {});
  }

  const signatureHeader = getHeader(req.headers, 'x-sfpy-signature');
  const timestampHeader = getHeader(req.headers, 'x-sfpy-timestamp');

  const result = await handleSafepayWebhook({
    rawBody,
    signatureHeader,
    timestampHeader,
  });

  res.status(result.status).json(result.body);
}
