import {
  appendQueryParams,
  getSafepayConfig,
  isSafeReturnUrl,
  isValidAmountPkr,
  isValidEmail,
  isValidId,
  type SafepayConfig,
} from './_lib/config.ts';
import { verifyBearerIdToken } from './_lib/firebaseAdmin.ts';

export interface CreateCheckoutInput {
  roundId: string;
  startupId: string;
  userId: string;
  amountPkr: number;
  investorEmail: string;
  clientType?: 'web' | 'mobile';
  returnUrl?: string;
  cancelUrl?: string;
  // Optional Flutter/mobile USD ledger metadata. Existing web callers can
  // omit all of these and keep the original PKR behaviour.
  amountUsd?: number;
  currency?: 'usd';
  investorName?: string;
  startupName?: string;
  roundTitle?: string;
  startupLogoUrl?: string;
  investorProcessingFeeAmount?: number;
  platformSuccessFeeAmount?: number;
  totalChargeAmount?: number;
  exchangeRate?: number;
  source?: 'flutter_client' | 'web';
}

export interface CreateCheckoutSuccess {
  checkoutUrl: string;
  trackerToken: string;
  environment: 'sandbox' | 'production';
}

export interface HttpResult<T> {
  status: number;
  body: T | { error: string; code?: string };
}

interface SafepayInitResponse {
  data?: {
    token?: string;
    tracker?: {
      token?: string;
    };
  };
  token?: string;
  status?: {
    message?: string;
    errors?: string[];
  };
}

interface MinimalRequest {
  method?: string;
  headers?: Record<string, string | string[] | undefined>;
  body?: unknown;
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

function resolveRequestOrigin(headers: MinimalRequest['headers']): string | undefined {
  const origin = getHeader(headers, 'origin');
  if (origin) return origin;
  const forwardedHost = getHeader(headers, 'x-forwarded-host') || getHeader(headers, 'host');
  if (!forwardedHost) return undefined;
  const proto = getHeader(headers, 'x-forwarded-proto') || 'https';
  return `${proto}://${forwardedHost}`;
}

export function validateCreateCheckoutInput(payload: unknown): {
  ok: true;
  data: CreateCheckoutInput;
} | {
  ok: false;
  error: string;
} {
  if (!payload || typeof payload !== 'object') {
    return { ok: false, error: 'Invalid request body.' };
  }
  const body = payload as Record<string, unknown>;
  const amountPkr = typeof body.amountPkr === 'string' ? Number(body.amountPkr) : body.amountPkr;

  if (!isValidId(body.roundId)) {
    return { ok: false, error: 'A valid roundId is required.' };
  }
  if (!isValidId(body.startupId)) {
    return { ok: false, error: 'A valid startupId is required.' };
  }
  if (!isValidId(body.userId)) {
    return { ok: false, error: 'A valid userId is required.' };
  }
  if (!isValidAmountPkr(amountPkr)) {
    return { ok: false, error: 'amountPkr must be a valid amount between 100 and 500,000,000 PKR.' };
  }
  if (!isValidEmail(body.investorEmail)) {
    return { ok: false, error: 'A valid investorEmail address is required.' };
  }

  const clientType = body.clientType === 'mobile' ? 'mobile' : 'web';
  const returnUrl = typeof body.returnUrl === 'string' && body.returnUrl.trim() ? body.returnUrl.trim() : undefined;
  const cancelUrl = typeof body.cancelUrl === 'string' && body.cancelUrl.trim() ? body.cancelUrl.trim() : undefined;

  if (returnUrl && !isSafeReturnUrl(returnUrl)) {
    return { ok: false, error: 'returnUrl must use https:, http:, or funderaa://payment/.' };
  }
  if (cancelUrl && !isSafeReturnUrl(cancelUrl)) {
    return { ok: false, error: 'cancelUrl must use https:, http:, or funderaa://payment/.' };
  }

  const optionalNumber = (value: unknown, field: string): { ok: true; value?: number } | { ok: false; error: string } => {
    if (value === undefined || value === null || value === '') return { ok: true };
    const parsed = typeof value === 'string' ? Number(value) : value;
    if (typeof parsed !== 'number' || !Number.isFinite(parsed) || parsed < 0) {
      return { ok: false, error: `${field} must be a non-negative number.` };
    }
    return { ok: true, value: parsed };
  };

  const amountUsd = optionalNumber(body.amountUsd, 'amountUsd');
  if (!amountUsd.ok) return { ok: false, error: amountUsd.error };
  const totalChargeAmount = optionalNumber(body.totalChargeAmount, 'totalChargeAmount');
  if (!totalChargeAmount.ok) return { ok: false, error: totalChargeAmount.error };
  const investorProcessingFeeAmount = optionalNumber(body.investorProcessingFeeAmount, 'investorProcessingFeeAmount');
  if (!investorProcessingFeeAmount.ok) return { ok: false, error: investorProcessingFeeAmount.error };
  const platformSuccessFeeAmount = optionalNumber(body.platformSuccessFeeAmount, 'platformSuccessFeeAmount');
  if (!platformSuccessFeeAmount.ok) return { ok: false, error: platformSuccessFeeAmount.error };
  const exchangeRate = optionalNumber(body.exchangeRate, 'exchangeRate');
  if (!exchangeRate.ok) return { ok: false, error: exchangeRate.error };

  if (amountUsd.value !== undefined && amountUsd.value <= 0) {
    return { ok: false, error: 'amountUsd must be greater than 0.' };
  }
  if (exchangeRate.value !== undefined && exchangeRate.value <= 0) {
    return { ok: false, error: 'exchangeRate must be greater than 0.' };
  }

  const optionalText = (value: unknown, max = 180): string | undefined =>
    typeof value === 'string' && value.trim() ? value.trim().slice(0, max) : undefined;
  const optionalLogoUrl = (value: unknown): string | undefined => {
    const text = optionalText(value, 500);
    return text && /^https?:\/\//i.test(text) ? text : undefined;
  };

  const currency = amountUsd.value !== undefined || body.currency !== undefined ? 'usd' : undefined;
  if (body.currency !== undefined && body.currency !== 'usd') {
    return { ok: false, error: 'currency must be usd when provided.' };
  }

  const source = body.source === 'flutter_client' ? 'flutter_client' : body.source === 'web' ? 'web' : undefined;

  return {
    ok: true,
    data: {
      roundId: body.roundId,
      startupId: body.startupId,
      userId: body.userId,
      amountPkr: Math.round(amountPkr),
      investorEmail: body.investorEmail.trim().toLowerCase(),
      clientType,
      returnUrl,
      cancelUrl,
      amountUsd: amountUsd.value,
      currency,
      investorName: optionalText(body.investorName, 120),
      startupName: optionalText(body.startupName, 160),
      roundTitle: optionalText(body.roundTitle, 160),
      startupLogoUrl: optionalLogoUrl(body.startupLogoUrl),
      investorProcessingFeeAmount: investorProcessingFeeAmount.value,
      platformSuccessFeeAmount: platformSuccessFeeAmount.value,
      totalChargeAmount: totalChargeAmount.value,
      exchangeRate: exchangeRate.value,
      source,
    },
  };
}

/**
 * Pure framework-agnostic checkout creator ready for Vercel, Cloudflare Workers, or Express.
 */
export async function handleCreateCheckout(
  rawPayload: unknown,
  options?: {
    config?: SafepayConfig;
    fallbackOrigin?: string;
    fetchImpl?: typeof fetch;
    authenticatedUid?: string;
  },
): Promise<HttpResult<CreateCheckoutSuccess>> {
  const validated = validateCreateCheckoutInput(rawPayload);
  if (!validated.ok) {
    return { status: 400, body: { error: validated.error, code: 'INVALID_INPUT' } };
  }

  const input = validated.data;
  if (options?.authenticatedUid && options.authenticatedUid !== input.userId) {
    return {
      status: 403,
      body: { error: 'Authenticated user does not match checkout userId.', code: 'FORBIDDEN' },
    };
  }

  const config = options?.config ?? getSafepayConfig(process.env, options?.fallbackOrigin);
  if (!config.publicKey || !config.secretKey) {
    return {
      status: 503,
      body: {
        error:
          'Safepay sandbox API keys are not configured on the server. Set SAFEPAY_PUBLIC_KEY and SAFEPAY_SECRET_KEY or use Manual Payment Proof.',
        code: 'SAFEPAY_NOT_CONFIGURED',
      },
    };
  }

  const fetchFn = options?.fetchImpl ?? fetch;
  const orderId = `FDR-${input.roundId}-${Date.now()}`;
  const amountInPaisa = Math.round(input.amountPkr * 100);

  let initJson: SafepayInitResponse;
  try {
    const response = await fetchFn(`${config.apiBaseUrl}/order/v1/init`, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'X-SFPY-MERCHANT-SECRET': config.secretKey,
      },
      body: JSON.stringify({
        client: config.publicKey,
        amount: amountInPaisa,
        currency: 'PKR',
        environment: config.env,
        metadata: {
          roundId: input.roundId,
          startupId: input.startupId,
          userId: input.userId,
          investorId: input.userId,
          investorEmail: input.investorEmail,
          amountPkr: input.amountPkr,
          orderId,
          ...(input.amountUsd !== undefined ? { amountUsd: input.amountUsd } : {}),
          ...(input.currency ? { currency: input.currency } : {}),
          ...(input.investorName ? { investorName: input.investorName } : {}),
          ...(input.startupName ? { startupName: input.startupName } : {}),
          ...(input.roundTitle ? { roundTitle: input.roundTitle } : {}),
          ...(input.startupLogoUrl ? { startupLogoUrl: input.startupLogoUrl } : {}),
          ...(input.investorProcessingFeeAmount !== undefined
            ? { investorProcessingFeeAmount: input.investorProcessingFeeAmount }
            : {}),
          ...(input.platformSuccessFeeAmount !== undefined
            ? { platformSuccessFeeAmount: input.platformSuccessFeeAmount }
            : {}),
          ...(input.totalChargeAmount !== undefined
            ? { totalChargeAmount: input.totalChargeAmount }
            : {}),
          ...(input.exchangeRate !== undefined ? { exchangeRate: input.exchangeRate } : {}),
          ...(input.source ? { source: input.source } : {}),
        },
      }),
    });

    initJson = (await response.json()) as SafepayInitResponse;

    if (!response.ok) {
      const apiMsg =
        initJson?.status?.errors?.join(', ') ||
        initJson?.status?.message ||
        `Safepay order initialization failed (${response.status}).`;
      return {
        status: 502,
        body: { error: apiMsg, code: 'SAFEPAY_INIT_FAILED' },
      };
    }
  } catch {
    return {
      status: 502,
      body: { error: 'Unable to reach Safepay order initialization service.', code: 'SAFEPAY_UNREACHABLE' },
    };
  }

  const trackerToken =
    initJson?.data?.token || initJson?.data?.tracker?.token || initJson?.token || '';

  if (!trackerToken || !isValidId(trackerToken)) {
    return {
      status: 502,
      body: { error: 'Safepay response did not include a valid tracker token.', code: 'INVALID_TRACKER' },
    };
  }

  const baseSuccessUrl =
    input.returnUrl ??
    (input.clientType === 'mobile'
      ? 'funderaa://payment/success'
      : config.successUrl);

  const baseCancelUrl =
    input.cancelUrl ??
    (input.clientType === 'mobile'
      ? 'funderaa://payment/cancel'
      : config.cancelUrl);

  const redirectUrl = appendQueryParams(baseSuccessUrl, {
    tracker: trackerToken,
    roundId: input.roundId,
    startupId: input.startupId,
    amountPkr: String(input.amountPkr),
  });

  const cancelUrl = appendQueryParams(baseCancelUrl, {
    tracker: trackerToken,
    roundId: input.roundId,
    startupId: input.startupId,
  });

  const checkoutUrl = appendQueryParams(config.checkoutBaseUrl, {
    env: config.env,
    beacon: trackerToken,
    source: 'custom',
    order_id: orderId,
    redirect_url: redirectUrl,
    cancel_url: cancelUrl,
  });

  return {
    status: 200,
    body: {
      checkoutUrl,
      trackerToken,
      environment: config.env,
    },
  };
}

/**
 * Default Vercel / Express / Node serverless handler for POST /api/safepay/create-checkout
 */
export default async function handler(req: MinimalRequest, res: MinimalResponse): Promise<void> {
  if (req.method !== 'POST') {
    res.setHeader?.('Allow', 'POST');
    res.status(405).json({ error: 'Method not allowed. Use POST.' });
    return;
  }

  const authHeader = getHeader(req.headers, 'authorization');
  let authenticatedUid: string | undefined;

  if (authHeader) {
    const verified = await verifyBearerIdToken(authHeader);
    if (!verified) {
      res.status(401).json({ error: 'Invalid Firebase authentication token.', code: 'UNAUTHORIZED' });
      return;
    }
    authenticatedUid = verified.uid;
  }

  const origin = resolveRequestOrigin(req.headers);
  const result = await handleCreateCheckout(req.body, {
    fallbackOrigin: origin,
    authenticatedUid,
  });

  res.status(result.status).json(result.body);
}
