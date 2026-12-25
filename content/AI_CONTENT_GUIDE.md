# Author an INSO Forge content pack

Use a new lowercase, hyphenated pack ID and keep entity slugs stable across releases. `npm run content:new-pack -- your-pack` creates a manifest and three empty directories. Keep authored content under `content/packages/<pack-id>/`; a ZIP must have `manifest.json` at the archive root, not inside an extra directory. The repository ships with no authored packs.

## File contract

| File | Contract |
| --- | --- |
| `manifest.json` | Required. Use `schemaVersion: 1`, a unique `packId`, a `packVersion`, and a localized `title`. Optional metadata: `description`, `author`, `tags`, `minAppVersion`. |
| `syllabus.json` | Optional array of `unit` and `topic` entries. Set `parentSlug` for hierarchy and `prerequisiteSlugs` for dependencies. Neither graph may contain cycles. |
| `lessons/<slug>.md` | YAML frontmatter plus Markdown. Separate translations using `:::en` and `:::ar` blocks terminated by `:::`. A single translation is permitted with a warning. |
| `problems/<slug>.json` | One problem with localized title, parts, prompts, and hints. Follow the problem schema for numeric answers, units, tolerance, significant figures, and rubric. Rubric totals must match declared part totals. |
| `assets/<filename>` | PNG, JPEG, WebP, or SVG. Refer to files as `assets/<filename>`; never use external assets, data URLs, or absolute paths. |

The generated JSON Schemas in `_schema/` are the field-level contract. Regenerate with `npm run content:schemas` after changing the Zod schemas. Do not put answer keys in prompts, figure captions, or hints.

Lesson frontmatter structure (replace the bracketed fields before submitting):

```markdown
---
slug: <lesson-slug>
topicSlug: <existing-topic-slug>
title:
  en: <English title>
  ar: <Arabic title>
---
:::en
<English Markdown>
:::
:::ar
<Arabic Markdown>
:::
```

## Math and figures

Write inline math as `$…$` or display math as `$$…$$`. Keep Arabic prose outside math spans. Use `^{A}_{Z}\text{X}` for isotopes; keep the mass number above the atomic number. Prefer `\frac`, `\sqrt`, `\ln`, `\exp`, `\pm`, `\mu`, `\sigma`, `\chi`, `\Delta`, `\mathrm`, `\times`, and `\rightarrow`. The complete macro allowlist lives in `services/api/src/lib/content-engine/mathcheck.ts`. Do not use custom TeX macros, external URLs, HTML, or math embedded inside code fences. In JSON, escape each TeX backslash as `\\`.

Prefer simple SVG paths and text with explicit `viewBox` and legible contrast on both light and dark backgrounds. Do not use scripts, embedded HTML, external resources, event handlers, or embedded fonts. Provide meaningful alt text in both languages. Use simple Markdown images. The supported custom tag names are `Callout`, `Figure`, `UnitCheck`, and `Spoiler`.

## Validate, review, publish

```sh
npm run content:validate -- content/packages/your-pack
npm run content:sync -- content/packages/your-pack --dry-run
npm run content:sync -- content/packages/your-pack
npm run content:sync -- content/packages/your-pack --publish
```

These commands use PostgreSQL to check existing slugs and compute the diff. Review warnings before committing. Re-importing unchanged content skips the existing rows; edits to a slug update the row rather than allocating a new one. Publish only after a reviewer checks the translations, physics, and grading criteria. No validation step installs sample content.
