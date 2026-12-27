# INSO Forge content templates

Copy a template, rename the slug, write both languages, validate, publish.
Content is served only through the authenticated API: full lesson/problem
bodies require an active plan (or a `sample-` slug for the free trial).
There is no public file URL and no download endpoint for paid content.

- `lesson.md` — bilingual lesson with hook, idea, derivation, lab link,
  worked example, traps, and a closing check.
- `problem.json` — olympiad problem with parts, hints ladder, rubric.
- `exam.md` — timed exam paper structure (theory / experimental).
- `question.md` — single concept question for drills and review.

Callouts inside lessons (rendered as designed cards):
`> [!IDEA]`, `> [!TRAP]`, `> [!LAB]`, `> [!CHECK]`, `> [!GOLD]`
Arabic equivalents: `> [!فكرة]`, `> [!فخ]`, `> [!مختبر]`, `> [!تحقق]`, `> [!ذهب]`
