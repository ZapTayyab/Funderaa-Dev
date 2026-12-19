export type SafepayEnvironment = 'sandbox' | 'production';

export interface SafepayConfig {
  env: SafepayEnvironment;
  apiBaseUrl: string;
  checkoutBaseUrl: string;
  publicKey: string;
  secretKey: string;
  webhookSecret: string;
  successUrl: string;
  cancelUrl: string;
}

const ID_PATTERN = /^[a-zA-Z0-9_-]{1,128}$/;
const EMAIL_PATTERN = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;

export function isValidId(value: unknown): value is string {
  return typeof value === 'string' && ID_PATTERN.test(value);
}

export function isValidEmail(value: unknown): value is string {
  return typeof value === 'string' && value.length >= 3 && value.length <= 254 && EMAIL_PATTERN.test(value);
}

export function isValidAmountPkr(value: unknown): value is number {
  return (
    typeof value === 'number' &&
    Number.isFinite(value) &&
    value >= 100 &&
    value <= 500_000_000
  );
}

export function isSafeHttpUrl(rawUrl: string): boolean {
  try {
    const parsed = new URL(rawUrl);
    return parsed.protocol === 'https:' || parsed.protocol === 'http:';
  } catch {
    return false;
  }
}

export function isSafeReturnUrl(rawUrl: string): boolean {
  if (isSafeHttpUrl(rawUrl)) return true;
  try {
    const parsed = new URL(rawUrl);
    // Strictly allow only Funderaa's payment return deep links for mobile clients
    return parsed.protocol === 'funderaa:' && parsed.hostname === 'payment';
  } catch {
    return false;
  }
}

export function appendQueryParams(baseUrl: string, params: Record<string, string>): string {
  const url = new URL(baseUrl);
  Object.entries(params).forEach(([key, val]) => {
    url.searchParams.set(key, val);
  });
  return url.toString();
}

export function getSafepayConfig(
  envSource: Record<string, string | undefined> = process.env,
  fallbackOrigin?: string,
): SafepayConfig {
  const rawEnv = (envSource.SAFEPAY_ENV || 'sandbox').trim().toLowerCase();
  const env: SafepayEnvironment = rawEnv === 'production' ? 'production' : 'sandbox';

  const apiBaseUrl =
    env === 'production'
      ? 'https://api.getsafepay.com'
      : 'https://sandbox.api.getsafepay.com';

  const checkoutBaseUrl =
    env === 'production'
      ? 'https://www.getsafepay.com/checkout/pay'
      : 'https://sandbox.api.getsafepay.com/checkout/pay';

  const safeOrigin =
    fallbackOrigin && isSafeHttpUrl(fallbackOrigin)
      ? fallbackOrigin.replace(/\/+$/, '')
      : 'http://localhost:3000';

  const envSuccess = envSource.SAFEPAY_SUCCESS_URL?.trim() || '';
  const envCancel = envSource.SAFEPAY_CANCEL_URL?.trim() || '';

  return {
    env,
    apiBaseUrl,
    checkoutBaseUrl,
    publicKey: (envSource.SAFEPAY_PUBLIC_KEY || '').trim(),
    secretKey: (envSource.SAFEPAY_SECRET_KEY || '').trim(),
    webhookSecret: (envSource.SAFEPAY_WEBHOOK_SECRET || '').trim(),
    successUrl:
      envSuccess && isSafeHttpUrl(envSuccess)
        ? envSuccess
        : `${safeOrigin}/my-investments?payment=safepay&status=success`,
    cancelUrl:
      envCancel && isSafeHttpUrl(envCancel)
        ? envCancel
        : `${safeOrigin}/my-investments?payment=safepay&status=cancelled`,
  };
}
