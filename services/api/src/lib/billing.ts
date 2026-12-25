import { createHmac } from 'node:crypto';
import { env } from '../env.js';
import { safeEqual } from './security.js';

export interface BillingAdapter {
  kind: 'manual' | 'stripe';
  stripeConfigured: boolean;
}

export function createBilling(): BillingAdapter {
  return {
    kind: env.BILLING_DRIVER,
    stripeConfigured: Boolean(env.STRIPE_SECRET_KEY && env.STRIPE_WEBHOOK_SECRET),
  };
}

export function verifyStripeSignature(raw: string, header: string, secret: string, toleranceSec = 300): boolean {
  const parts = Object.fromEntries(header.split(',').map((p) => {
    const [k, v] = p.split('=');
    return [k, v ?? ''];
  }));
  const timestamp = parts.t ?? '';
  const signature = parts.v1 ?? '';
  if (!timestamp || !signature) return false;
  const age = Math.abs(Date.now() / 1000 - Number(timestamp));
  if (!Number.isFinite(age) || age > toleranceSec) return false;
  const expected = createHmac('sha256', secret).update(`${timestamp}.${raw}`).digest('hex');
  return safeEqual(expected, signature);
}
