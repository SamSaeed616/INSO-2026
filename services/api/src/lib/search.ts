const TASHKEEL = /[\u064B-\u065F\u0670]/g;

/** Arabic diacritic, letter, and digit normalizer used by search indexes. */
export function normalizeSearchText(input: string): string {
  return input
    .replace(TASHKEEL, '')
    .replace(/[أإآ]/g, 'ا')
    .replace(/ة/g, 'ه')
    .replace(/ى/g, 'ي')
    .replace(/[٠-٩]/g, (d) => String('٠١٢٣٤٥٦٧٨٩'.indexOf(d)))
    .replace(/[۰-۹]/g, (d) => String('۰۱۲۳۴۵۶۷۸۹'.indexOf(d)))
    .toLowerCase()
    .replace(/\s+/g, ' ')
    .trim();
}

export function searchBlob(parts: Array<string | null | undefined>): string {
  return normalizeSearchText(parts.filter(Boolean).join(' '));
}

/** Builds a parameterized ILIKE predicate against a normalized search_text column. */
export function ilikePattern(term: string): string {
  const norm = normalizeSearchText(term).replace(/[%_\\]/g, ' ');
  return `%${norm}%`;
}
