import crypto from 'node:crypto';

export interface WebhookVerificationResult {
  valid: boolean;
  reason?: string;
}

const DEFAULT_MAX_AGE_SECONDS = 300;

function timingSafeHexEqual(receivedHex: string, expectedHex: string): boolean {
  const normalizedReceived = receivedHex.trim().toLowerCase();
  const normalizedExpected = expectedHex.trim().toLowerCase();
  if (normalizedReceived.length !== normalizedExpected.length) {
    return false;
  }
  const receivedBuf = Buffer.from(normalizedReceived, 'utf8');
  const expectedBuf = Buffer.from(normalizedExpected, 'utf8');
  return crypto.timingSafeEqual(receivedBuf, expectedBuf);
}

/**
 * Verifies Safepay webhook HMAC-SHA256 signatures against the raw request body.
 * Supports both:
 * 1) Timestamped v2 header format: X-SFPY-TIMESTAMP + "." + rawBody, X-SFPY-SIGNATURE: sha256=<hex>
 * 2) Direct raw-body HMAC-SHA256 digest header: X-SFPY-SIGNATURE: <hex> or sha256=<hex>
 */
export function verifySafepaySignature(params: {
  rawBody: string | Buffer;
  signatureHeader: string | undefined;
  timestampHeader?: string | undefined;
  webhookSecret: string;
  maxAgeSeconds?: number;
}): WebhookVerificationResult {
  const {
    rawBody,
    signatureHeader,
    timestampHeader,
    webhookSecret,
    maxAgeSeconds = DEFAULT_MAX_AGE_SECONDS,
  } = params;

  if (!webhookSecret.trim()) {
    return { valid: false, reason: 'Webhook secret is not configured on the server.' };
  }
  if (!signatureHeader || !signatureHeader.trim()) {
    return { valid: false, reason: 'Missing X-SFPY-SIGNATURE header.' };
  }

  const rawText = Buffer.isBuffer(rawBody) ? rawBody.toString('utf8') : rawBody;
  if (!rawText) {
    return { valid: false, reason: 'Empty webhook body.' };
  }

  const cleanedSignature = signatureHeader.trim().replace(/^sha256=/i, '');

  // If Safepay sends a timestamp header, validate freshness and verify `${timestamp}.${rawBody}`
  if (timestampHeader && timestampHeader.trim()) {
    const parsedTime = Date.parse(timestampHeader.trim());
    if (Number.isNaN(parsedTime)) {
      return { valid: false, reason: 'Invalid X-SFPY-TIMESTAMP header.' };
    }
    const ageSeconds = Math.abs(Date.now() - parsedTime) / 1000;
    if (ageSeconds > maxAgeSeconds) {
      return { valid: false, reason: 'Webhook timestamp outside allowed freshness window.' };
    }

    const signedPayload = `${timestampHeader.trim()}.${rawText}`;
    const expectedTimestamped = crypto
      .createHmac('sha256', webhookSecret)
      .update(signedPayload, 'utf8')
      .digest('hex');

    if (timingSafeHexEqual(cleanedSignature, expectedTimestamped)) {
      return { valid: true };
    }
    return { valid: false, reason: 'Invalid timestamped HMAC-SHA256 signature.' };
  }

  // Fallback for Safepay webhook configurations signing only the raw body bytes
  const expectedDirect = crypto
    .createHmac('sha256', webhookSecret)
    .update(rawText, 'utf8')
    .digest('hex');

  if (timingSafeHexEqual(cleanedSignature, expectedDirect)) {
    return { valid: true };
  }

  return { valid: false, reason: 'Invalid HMAC-SHA256 signature.' };
}
