import katex from 'katex';

/** Macros supported by both KaTeX and flutter_math_fork for offline rendering. */
export const MACRO_ALLOWLIST = new Set([
  'frac', 'sqrt', 'sum', 'int', 'prod', 'ln', 'log', 'exp', 'sin', 'cos', 'tan',
  'pm', 'mp', 'times', 'cdot', 'div', 'ast', 'circ',
  'sigma', 'mu', 'chi', 'Delta', 'delta', 'alpha', 'beta', 'gamma', 'Gamma',
  'theta', 'Theta', 'lambda', 'Lambda', 'nu', 'pi', 'Pi', 'rho', 'tau', 'phi',
  'Phi', 'omega', 'Omega', 'epsilon', 'varepsilon', 'eta', 'kappa', 'psi', 'Psi',
  'approx', 'equiv', 'neq', 'leq', 'geq', 'll', 'gg', 'sim', 'propto', 'to',
  'rightarrow', 'leftarrow', 'Rightarrow', 'Leftarrow', 'leftrightarrow', 'mapsto',
  'text', 'mathrm', 'mathbf', 'mathit', 'left', 'right', 'big', 'Big', 'bigg', 'Bigg',
  'overline', 'underline', 'bar', 'hat', 'vec', 'dot', 'ddot', 'tilde',
  'infty', 'partial', 'nabla', 'quad', 'qquad', 'ldots', 'cdots',
  'langle', 'rangle', 'vert', 'Vert', 'binom', 'limits', 'displaystyle', 'textstyle',
  'operatorname', 'boxed', 'substack', 'over', 'choose', 'atop',
  'prime', 'circ', 'degree', 'hbar', 'ell', 'Re', 'Im',
]);

export interface MathSpan {
  expr: string;
  display: boolean;
}

export function extractMath(input: string): MathSpan[] {
  const spans: MathSpan[] = [];
  const re = /\$\$([\s\S]+?)\$\$|(?<!\\)\$([^$\n]+?)\$/g;
  let match: RegExpExecArray | null;
  while ((match = re.exec(input))) {
    if (match[1] != null) spans.push({ expr: match[1].trim(), display: true });
    else if (match[2] != null) spans.push({ expr: match[2].trim(), display: false });
  }
  return spans;
}

export function unsupportedMacros(expr: string): string[] {
  const found = expr.match(/\\[A-Za-z]+/g) ?? [];
  const bad = new Set<string>();
  for (const token of found) {
    const name = token.slice(1);
    if (!MACRO_ALLOWLIST.has(name)) bad.add(name);
  }
  return [...bad];
}

export function assertMathCompatible(expr: string, display: boolean): void {
  const bad = unsupportedMacros(expr);
  if (bad.length) {
    const error = new Error(`UNSUPPORTED_MACRO:${bad.join(',')}`);
    throw error;
  }
  katex.renderToString(expr, { throwOnError: true, displayMode: display });
}

export function mathIssues(text: string): { expr: string; message: string }[] {
  const issues: { expr: string; message: string }[] = [];
  for (const span of extractMath(text)) {
    try {
      assertMathCompatible(span.expr, span.display);
    } catch (error) {
      issues.push({ expr: span.expr, message: error instanceof Error ? error.message : 'MATH' });
    }
  }
  return issues;
}
