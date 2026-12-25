You are taking over an existing, partially completed project in this directory (`/home/alaa/Desktop/INSO 2026`) that was originally started with Cursor. Your job is to audit what already exists, finish everything missing or broken, and accurately fulfill the original prompt below—while strictly minimizing token consumption.

## Strict Token-Efficiency Rules
1. Explore cheaply first: inspect the directory tree and key config/entry files only. Ignore build artifacts, caches, lockfiles, generated code, and binary assets (`build/`, `.dart_tool/`, `node_modules/`, `__pycache__/`, `.venv/`, `dist/`, `.git/`, `*.lock`, `*.g.dart`, `*.freezed.dart`, media/assets).
2. Read selectively: use targeted search (`grep`/ripgrep) and partial reads instead of reading entire large files or unrelated modules. Never re-read files unnecessarily.
3. Surgical edits only: reuse solid existing code and conventions. Make targeted edits/diffs—do NOT rewrite full working files, reformat untouched code, or add unrequested extras/placeholders/sample data.
4. Concise output: zero filler, zero long explanations, and never paste full file contents in chat. Report only decisions, file paths, brief diffs/summaries, and verification results.
5. Batch verification: do not run analyzers, builds, or tests after every tiny edit. Run targeted checks at logical milestones and inspect only the relevant error lines—not full verbose logs.
6. Security & blockers: never read, print, or expose `.env` files, API keys, or secrets. If a critical requirement is ambiguous or an external credential/service is missing, stop and ask concisely instead of guessing.

## Required Two-Phase Workflow

### Phase 1 — Audit & Execution Plan (STOP after this phase)
1. Map the current repository structure and identify what Cursor already built (and any obvious syntax/config/incomplete stubs).
2. Compare the codebase strictly against every requirement in SPEC.md
3. Output a compact status checklist grouped as:
   - `[DONE]` — working and matches spec (leave untouched)
   - `[PARTIAL/BROKEN]` — file path + exact gap or bug
   - `[MISSING]` — file/module still needed
4. Provide a minimal, ordered step-by-step execution plan (grouped into clean stages so nothing is reworked twice).
5. **STOP and wait for my approval before modifying any files.**

### Phase 2 — Execution (only after I approve)
1. Execute the approved plan step by step. Fix broken/partial items before building dependent missing features.
2. Keep existing architecture and naming consistent wherever it already works well.
3. Verify at the end of each major stage with targeted checks (analyzer/lint/typecheck/tests/build relevant to the stack) and fix any errors introduced.
4. Finish with a concise summary: files created/modified, features completed, verification commands run (pass/fail), and any manual steps left for me (e.g., env vars, API keys, external deployment).

<ORIGINAL_PROMPT>
at SPEC.md file.