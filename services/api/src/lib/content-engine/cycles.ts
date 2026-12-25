export interface PrereqNode {
  slug: string;
  prerequisiteSlugs: string[];
}

export function detectCycle(nodes: PrereqNode[]): string[] | null {
  const known = new Set(nodes.map((n) => n.slug));
  const adj = new Map<string, string[]>();
  for (const node of nodes) {
    adj.set(node.slug, node.prerequisiteSlugs.filter((slug) => known.has(slug)));
  }
  const color = new Map<string, 0 | 1 | 2>();
  const dfs = (slug: string, stack: string[]): string[] | null => {
    color.set(slug, 1);
    for (const next of adj.get(slug) ?? []) {
      const state = color.get(next) ?? 0;
      if (state === 1) return [...stack, slug, next];
      if (state === 0) {
        const found = dfs(next, [...stack, slug]);
        if (found) return found;
      }
    }
    color.set(slug, 2);
    return null;
  };
  for (const node of nodes) {
    if ((color.get(node.slug) ?? 0) === 0) {
      const found = dfs(node.slug, []);
      if (found) return found;
    }
  }
  return null;
}

export function missingPrereqs(nodes: PrereqNode[]): { slug: string; missing: string }[] {
  const known = new Set(nodes.map((n) => n.slug));
  const out: { slug: string; missing: string }[] = [];
  for (const node of nodes) {
    for (const pre of node.prerequisiteSlugs) {
      if (!known.has(pre)) out.push({ slug: node.slug, missing: pre });
    }
  }
  return out;
}
