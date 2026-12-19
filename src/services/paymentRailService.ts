import { auth } from '../lib/firebase';

export type PaymentRailType = 'safepay' | 'manual';

export interface CheckoutRequest {
  roundId: string;
  startupId: string;
  userId: string;
  amountPkr: number;
  investorEmail: string;
  paymentMethod: 'safepay' | 'manual_bank' | 'easypaisa';
  manualReference?: string;
  clientType?: 'web' | 'mobile';
  returnUrl?: string;
  cancelUrl?: string;
}

export interface SafepayCheckoutResult {
  ok: true;
  rail: 'safepay';
  checkoutUrl: string;
  trackerToken: string;
  environment: 'sandbox' | 'production';
}

export interface ManualProofResult {
  ok: true;
  rail: 'manual';
  paymentReference: string;
}

export interface CheckoutFailure {
  ok: false;
  rail: PaymentRailType;
  code?: string;
  error: string;
}

export type CheckoutResult = SafepayCheckoutResult | ManualProofResult | CheckoutFailure;

export interface PaymentRailService {
  initiateCheckout: (request: CheckoutRequest) => Promise<CheckoutResult>;
}

async function getFirebaseIdTokenIfAvailable(): Promise<string | null> {
  const user = auth.currentUser;
  if (!user) return null;
  try {
    return await user.getIdToken();
  } catch {
    return null;
  }
}

function isSafeRedirectUrl(rawUrl: string): boolean {
  try {
    const parsed = new URL(rawUrl);
    return parsed.protocol === 'https:' || parsed.protocol === 'http:';
  } catch {
    return false;
  }
}

class FunderaaPaymentRailService implements PaymentRailService {
  private readonly apiBaseUrl: string;

  constructor(apiBaseUrl = '') {
    this.apiBaseUrl = apiBaseUrl.replace(/\/+$/, '');
  }

  async initiateCheckout(request: CheckoutRequest): Promise<CheckoutResult> {
    if (request.paymentMethod !== 'safepay') {
      return {
        ok: true,
        rail: 'manual',
        paymentReference: request.manualReference?.trim() || `REF-${Date.now()}`,
      };
    }

    try {
      const idToken = await getFirebaseIdTokenIfAvailable();
      const headers: Record<string, string> = {
        'Content-Type': 'application/json',
      };
      if (idToken) {
        headers.Authorization = `Bearer ${idToken}`;
      }

      const response = await fetch(`${this.apiBaseUrl}/api/safepay/create-checkout`, {
        method: 'POST',
        headers,
        body: JSON.stringify({
          roundId: request.roundId,
          startupId: request.startupId,
          userId: request.userId,
          amountPkr: request.amountPkr,
          investorEmail: request.investorEmail,
          clientType: request.clientType ?? 'web',
          ...(request.returnUrl ? { returnUrl: request.returnUrl } : {}),
          ...(request.cancelUrl ? { cancelUrl: request.cancelUrl } : {}),
        }),
      });

      const payload = (await response.json()) as {
        checkoutUrl?: string;
        trackerToken?: string;
        environment?: 'sandbox' | 'production';
        error?: string;
        code?: string;
      };

      if (!response.ok || !payload.checkoutUrl || !payload.trackerToken) {
        return {
          ok: false,
          rail: 'safepay',
          code: payload.code,
          error:
            payload.error ||
            'Could not start Safepay checkout. You can submit a Manual Payment Proof instead.',
        };
      }

      if (!isSafeRedirectUrl(payload.checkoutUrl)) {
        return {
          ok: false,
          rail: 'safepay',
          code: 'UNSAFE_CHECKOUT_URL',
          error: 'Received an invalid checkout redirect URL from the server.',
        };
      }

      return {
        ok: true,
        rail: 'safepay',
        checkoutUrl: payload.checkoutUrl,
        trackerToken: payload.trackerToken,
        environment: payload.environment ?? 'sandbox',
      };
    } catch {
      return {
        ok: false,
        rail: 'safepay',
        code: 'NETWORK_ERROR',
        error:
          'Payment service is temporarily unreachable. Please try again or use Manual Payment Proof.',
      };
    }
  }
}

export const paymentRailService: PaymentRailService = new FunderaaPaymentRailService();
