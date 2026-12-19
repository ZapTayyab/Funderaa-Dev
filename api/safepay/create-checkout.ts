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
          investorEmail: input.investorEmail,
          amountPkr: input.amountPkr,
          orderId,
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
