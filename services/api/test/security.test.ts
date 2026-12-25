import { describe, expect, it } from 'vitest';
import { hasRole, ADMIN_ROLES } from '../src/lib/rbac.js';
import { createSlidingWindow } from '../src/lib/security.js';

describe('security boundaries', () => {
  it('expires requests at the sliding-window boundary and isolates clients', () => {
    const limiter = createSlidingWindow(2, 1000);
    expect(limiter.hit('a', 0).ok).toBe(true);
    expect(limiter.hit('a', 100).ok).toBe(true);
    expect(limiter.hit('a', 999)).toEqual({ ok: false, remaining: 0, retryAfterMs: 1 });
    expect(limiter.hit('b', 999).ok).toBe(true);
    expect(limiter.hit('a', 1000).ok).toBe(true);
  });
  it('keeps restricted admin actions unavailable to students, coaches and editors', () => {
    for (const role of ['STUDENT', 'COACH', 'EDITOR', 'unknown']) expect(hasRole(role, ADMIN_ROLES)).toBe(false);
    expect(hasRole('SUPER_ADMIN', ADMIN_ROLES)).toBe(true);
  });
});
