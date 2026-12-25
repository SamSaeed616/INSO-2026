export class HttpError extends Error {
  constructor(
    public statusCode: number,
    public code: string,
    message?: string,
    public details?: unknown,
  ) {
    super(message ?? code);
  }
}

export function assertFound<T>(value: T | null | undefined, code = 'NOT_FOUND'): T {
  if (value == null) throw new HttpError(404, code);
  return value;
}
