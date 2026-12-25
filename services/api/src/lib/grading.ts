export function normalizeUnit(unit: string): string {
  return unit
    .trim()
    .toLowerCase()
    .replace(/μ/g, 'u')
    .replace(/⁻/g, '-')
    .replace(/¹/g, '1')
    .replace(/²/g, '2')
    .replace(/³/g, '3')
    .replace(/\s+/g, '');
}

export function countSigFigs(raw: string): number {
  const cleaned = raw.trim().replace(/^[+-]/, '').replace(/,/g, '');
  if (!cleaned || !/\d/.test(cleaned)) return 0;
  const [mantissa] = cleaned.toLowerCase().split('e');
  const body = mantissa ?? cleaned;
  if (!body.includes('.')) {
    const digits = body.replace(/\D/g, '').replace(/^0+/, '').replace(/0+$/, '');
    return digits.length;
  }
  const [whole, frac] = body.split('.');
  const wholeDigits = (whole ?? '').replace(/\D/g, '').replace(/^0+/, '');
  const fracDigits = (frac ?? '').replace(/\D/g, '');
  if (!wholeDigits) return fracDigits.replace(/^0+/, '').length;
  return wholeDigits.length + fracDigits.length;
}

export function withinTolerance(given: number, expected: number, percent: number): boolean {
  if (!Number.isFinite(given) || !Number.isFinite(expected)) return false;
  if (expected === 0) return Math.abs(given) <= Math.abs(percent) / 100;
  return (Math.abs(given - expected) / Math.abs(expected)) * 100 <= percent + 1e-9;
}

export interface NumericKey {
  value: number;
  tolerancePercent: number;
  unit?: string;
  sigFigs?: number;
}

export interface GradePartInput {
  value: number | null;
  unit?: string;
  rubricPoints: number;
  rubricAwarded: number;
  key: NumericKey | null;
  maxPoints: number;
}

export interface GradePartResult {
  numericMatch: boolean | null;
  unitMismatch: boolean;
  sigFigWarning: boolean;
  awarded: number;
}

export function gradePart(input: GradePartInput): GradePartResult {
  let numericMatch: boolean | null = null;
  let unitMismatch = false;
  let sigFigWarning = false;
  if (input.key && input.value != null) {
    numericMatch = withinTolerance(input.value, input.key.value, input.key.tolerancePercent);
    if (input.key.unit) {
      unitMismatch = normalizeUnit(input.unit ?? '') !== normalizeUnit(input.key.unit);
    }
    if (input.key.sigFigs && input.value != null) {
      const claimed = countSigFigs(String(input.value));
      sigFigWarning = claimed > 0 && claimed !== input.key.sigFigs;
    }
  }
  let awarded = input.rubricAwarded;
  if (input.rubricPoints <= 0 && input.key) {
    const numericOk = numericMatch === true && !unitMismatch;
    awarded = numericOk ? input.maxPoints : 0;
  }
  awarded = Math.max(0, Math.min(input.maxPoints, awarded));
  return { numericMatch, unitMismatch, sigFigWarning, awarded };
}
