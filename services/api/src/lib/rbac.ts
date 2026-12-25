export const ROLES = ['STUDENT', 'COACH', 'EDITOR', 'ADMIN', 'SUPER_ADMIN'] as const;
export type Role = (typeof ROLES)[number];

const RANK: Record<Role, number> = {
  STUDENT: 0,
  COACH: 1,
  EDITOR: 2,
  ADMIN: 3,
  SUPER_ADMIN: 4,
};

export function isRole(value: string): value is Role {
  return (ROLES as readonly string[]).includes(value);
}

export function hasRole(role: string, allowed: readonly Role[]): boolean {
  return isRole(role) && allowed.includes(role);
}

export function outranks(actor: string, target: string): boolean {
  if (!isRole(actor) || !isRole(target)) return false;
  return RANK[actor] > RANK[target];
}

export const CONTENT_ROLES = ['EDITOR', 'ADMIN', 'SUPER_ADMIN'] as const satisfies readonly Role[];
export const ADMIN_ROLES = ['ADMIN', 'SUPER_ADMIN'] as const satisfies readonly Role[];
export const STAFF_ROLES = ['EDITOR', 'ADMIN', 'SUPER_ADMIN'] as const satisfies readonly Role[];
