# MASTER ENGINEERING & DESIGN SPECIFICATION
## Build the Complete Cross-Platform INSO Preparation Platform (Flutter + Fastify API + PostgreSQL)

You are acting as a **Principal Flutter Architect, Backend & Security Staff Engineer, and Product Designer**. Build the **entire production-ready platform end-to-end** in one clean monorepo — cross-platform **Flutter** client (Web primary, Android, iOS, Desktop ready), **ultra-smooth Flutter Web engine splash/preloader**, **hardened TypeScript backend API**, **PostgreSQL database**, **role-gated Admin Console**, **corner screen-aware AI assistant**, **pure-Dart interactive physics Virtual Labs**, and an **idempotent 8-stage Vibe-Coding Content Ingestion Engine**.

**Zero placeholders. Zero fake TODO stubs. Zero skipped files. Zero mock educational content.**

---

## 0. HARD ARCHITECTURAL DECISIONS (DO NOT WAVER OR SUBSTITUTE)

Lock every technology choice below to eliminate guesswork and cross-runtime conflicts:

| Layer | Locked Choice | Why |
|---|---|---|
| **Frontend Client** | **Flutter (latest stable, Dart 3, null-safe)** — Web (CanvasKit renderer default for crisp math, charts, & screen capture) + Mobile/Desktop responsive | One unified codebase, offline-capable, smooth 60fps custom physics & math painting |
| **State Management** | **`flutter_riverpod`** (strict `Notifier` / `AsyncNotifier`; ZERO business logic inside `build()`) | Clean separation between UI widgets and math/sync/exam engines |
| **Navigation / URLs** | **`go_router`** with `usePathUrlStrategy()` (clean paths like `/pricing`, `/app/lab`, `/admin/import` — NO `#/` hashes!) | Real shareable URLs, route guards, deep links |
| **Local Offline DB** | **`drift`** (SQLite; `drift/wasm` or `drift_flutter` cross-platform web + mobile support) | Type-safe offline cache, exam crash-recovery drafts, sync queue, SM-2 queue |
| **HTTP / SSE Client** | **`dio`** (`withCredentials = true` on Web via `BrowserHttpClientAdapter`, Bearer token interceptor on Mobile/Desktop) | Unified API/upload/streaming handling |
| **Math Rendering** | **`flutter_math_fork`** inside custom bidi-safe `SmartMathText` widget (100% offline!) | Never relies on slow external MathJax WebViews; isolates LTR isotopes inside RTL Arabic |
| **Charts** | **`fl_chart`** | Linear regression, Poisson noise scatter, residuals, radar/bar analytics |
| **Backend API** | **Node.js (LTS) + TypeScript (`strict: true`) + Fastify + Zod + Drizzle ORM** | Same runtime handles `katex` dry-parse validation, `sharp` WebP conversion, SVG sanitization, ZIP hardening, SSE streaming, & REST API with zero dual-runtime friction |
| **Database** | **PostgreSQL 16+** (`drizzle-kit` migrations + `docker-compose.yml`) | Normalized relational integrity, advisory locks, full-text search |
| **Authentication** | **Custom Hardened Dual-Transport Auth** (`argon2` Argon2id hashing + opaque 256-bit DB sessions stored as SHA-256 hashes): `HttpOnly; SameSite=Lax; Secure(prod)` cookie on Web **AND** `Authorization: Bearer` in `flutter_secure_storage` on Mobile/Desktop | Works identically & securely across Flutter Web, Android, iOS, and Desktop without third-party auth adapter bugs |
| **File Storage** | **`StorageAdapter`** interface (`LocalDisk` at `./storage/uploads` in dev + `S3/Cloudflare R2` in prod via `.env`) | Zero crash when cloud keys are absent |
| **AI Provider** | **Provider-agnostic LLM Adapter** (`openai-compatible` \| `gemini` \| `anthropic`) configured purely via `.env`, supporting SSE streaming + vision | Works with any provider without code changes |
| **Testing** | **Backend:** `vitest` · **Flutter:** `flutter test` (`dart analyze` zero issues) | End-to-end math, parser, ingestion, & RBAC verification |

### Monorepo Directory Tree (Create Exactly This Structure)
```text
/
├── docker-compose.yml                 # Postgres 16 + optional prod Nginx/API profile
├── .env.example                       # Fully documented env vars (zero real secrets)
├── package.json                       # Workspace root scripts (dev, api:*, content:*, test, lint)
├── README.md                          # Zero-to-running guide, admin bootstrap, Nginx SPA config, Vibe-Coding workflow
├── nginx/
│   └── default.conf.example           # SPA fallback (try_files $uri /index.html), CSP, COOP/COEP note, /api proxy
├── content/
│   ├── AI_CONTENT_GUIDE.md            # Exact contract for future AI sessions creating lessons/problems/SVGs
│   ├── _schema/                       # Auto-generated JSON Schemas from Zod (manifest, syllabus, lesson, problem)
│   └── packages/                      # EMPTY initially (.gitkeep only) — future drop-in packs live here
├── services/api/
│   ├── package.json
│   ├── tsconfig.json
│   ├── drizzle.config.ts
│   ├── scripts/
│   │   ├── seed-admin.ts              # Seeds ONLY 1 SUPER_ADMIN (prints 1-time generated password in dev)
│   │   ├── export-schemas.ts          # Exports Zod schemas -> content/_schema/*.json
│   │   ├── content-new-pack.ts        # Scaffolds empty valid pack folder
│   │   ├── content-validate.ts        # Dry-run Stages 1-6 validator
│   │   └── content-sync.ts            # Full Stages 1-8 atomic DB ingestion
│   └── src/
│       ├── server.ts                  # Fastify bootstrap, security headers, CORS, routes, graceful shutdown
│       ├── env.ts                     # Zod-validated environment config
│       ├── db/                        # index.ts, schema/*.ts, migrations/
│       ├── lib/
│       │   ├── auth.ts                # Argon2id, opaque sessions, dual cookie/bearer, RBAC guards, TOTP scaffold
│       │   ├── security.ts            # Rate limiter, magic-byte check, SVG sanitizer, zip-slip/bomb guard, redaction
│       │   ├── storage.ts             # StorageAdapter (LocalDisk + S3/R2)
│       │   ├── email.ts               # EmailAdapter (Console dev logger + SMTP/Resend prod)
│       │   ├── billing.ts             # BillingAdapter (Coupons/Manual live + Stripe webhook scaffold)
│       │   ├── ai.ts                  # Provider-agnostic streaming + vision adapter + Socratic prompt guardrails
│       │   ├── search.ts              # Arabic diacritic/letter/digit normalizer + Postgres search builder
│       │   └── content-engine/        # Shared 8-stage ingestion core used by BOTH CLI and /api/admin/import
│       └── routes/                    # health, auth, public, study, labs, exams, ai, support, media, admin
└── apps/inso_app/
    ├── pubspec.yaml
    ├── assets/
    │   ├── fonts/                     # BUNDLED LOCALLY! Cairo, IBM Plex Sans Arabic, Plus Jakarta Sans, Space Grotesk, JetBrains Mono (prevents CanvasKit missing-glyph boxes!)
    │   └── images/                    # Brand SVG mark only (zero stock photos, zero fake avatars)
    ├── web/
    │   ├── index.html                 # Ultra-simple, instant-paint HTML preloader shell + metadata + noscript fallback
    │   ├── splash.css                 # Minimal luminous CSS animations, light/dark instant match, hairline progress bar
    │   ├── splash.js                  # Locale/theme pre-read, rotating phrases, progress easing, error/timeout recovery, flutter-first-frame fade-out
    │   ├── flutter_bootstrap.js       # Custom Flutter loader hooking engine download/init milestones into splash.js
    │   ├── manifest.json              # PWA manifest
    │   └── icons/                     # Clean geometric brand icons generated via SVG/script (no stock!)
    ├── lib/
    │   ├── main.dart                  # usePathUrlStrategy(), ProviderScope, theme/locale bootstrap
    │   ├── app.dart                   # MaterialApp.router + global Corner AI Overlay wrapper + Offline Banner
    │   ├── core/
    │   │   ├── config/app_config.dart # SINGLE SOURCE OF TRUTH: brand name, API base URL, editions (2024-2027+), roadmap, links
    │   │   ├── theme/                 # app_colors.dart, app_theme.dart, glass_box.dart (light + dark tokens)
    │   │   ├── l10n/                  # Typed AR (RTL) & EN (LTR) dictionaries + localeProvider
    │   │   ├── router/app_router.dart # GoRouter with auth/role/maintenance guards & smooth page transitions
    │   │   ├── network/api_client.dart# Dio + credentials/bearer interceptor + SSE helper + error mapper
    │   │   ├── database/app_db.dart   # Drift offline database (cache, drafts, sync queue, SM-2 mirror)
    │   │   ├── physics/               # Pure Dart engines: attenuation, inverse_square, half_life, regression, uncertainty_parser, units
    │   │   ├── learning/              # Pure Dart SM-2 scheduler, sig-fig & tolerance grader, Arabic normalizer
    │   │   └── widgets/               # SmartMathText, SafeMarkdownView, GlassCard, EmptyState, OrbitalLogo, CommandPalette, AiRedactMask
    │   └── features/
    │       ├── marketing/             # /, /about, /pricing, /support, /syllabus, /changelog, legal, 404, maintenance
    │       ├── auth/                  # /login, /register, /forgot-password, /reset-password, /verify-email
    │       ├── ai_assistant/          # Corner orb, corner morphed drawer, context provider, RepaintBoundary capture
    │       ├── shell/                 # Responsive AppShell (student) + AdminShell + Navigation + OfflineBanner
    │       ├── dashboard/             # /app
    │       ├── learn/                 # /app/learn, /app/learn/:slug
    │       ├── problems/              # /app/problems, /app/problems/:slug
    │       ├── virtual_lab/           # /app/lab (5 live pure-Dart interactive tools!)
    │       ├── exam_mode/             # /app/exam (Linear Lock + Free Nav + 10s autosave + report)
    │       ├── mistakes_review/       # /app/mistakes, /app/review (SM-2 runner)
    │       ├── analytics/             # /app/analytics
    │       ├── account/               # /app/notes, /app/billing, /app/settings, /app/cohort
    │       └── admin/                 # /admin/* (all 10 hardened management modules)
    └── test/                          # Widget & pure-Dart unit tests
```

---

## 1. NON-NEGOTIABLE RULES

1. **ZERO INITIAL EDUCATIONAL CONTENT**: Do NOT seed, hardcode, or invent any sample lessons, exam problems, placeholder diagrams, student testimonials, user counts, fake team photos, fake changelogs, or dummy support tickets.
   - The **ONLY** seeded database record is **1 `SUPER_ADMIN` user** created by `npm run db:seed:admin`.
   - Every content-dependent list/panel displays a bespoke, minimal geometric **Empty State** (`CustomPainter`/SVG + honest message + actionable CTA).
   - Pure mathematical tools (5 Virtual Labs + Landing Hero mini-attenuation widget) compute live from physics formulas with **zero DB dependency**.
2. **NO CODEGEN/BLOAT TRAPS**: Bundle ALL fonts locally inside `apps/inso_app/assets/fonts/` (add them in `pubspec.yaml`) — NEVER rely solely on runtime `google_fonts` HTTP fetching in CanvasKit Web, otherwise Arabic characters render as empty boxes offline or flicker. Include clear instructions/download script to bundle `.ttf` weights locally, OR fail loudly if missing.
3. **STRICT BILINGUAL RTL/LTR (`AR` + `EN`)**: Every label, validation message, error toast, tooltip, email, and empty state supports Arabic (`TextDirection.rtl`, `IBM Plex Sans Arabic` + `Cairo`) and English (`TextDirection.ltr`, `Plus Jakarta Sans` + `Space Grotesk`). Always use `EdgeInsetsDirectional`, `AlignmentDirectional`, `BorderRadiusDirectional`, `PositionedDirectional` — NEVER hardcode `left`/`right` in layout code!
4. **FILE SIZE & MODULARITY**: Keep UI widget files focused (`<= 250–300` lines). Extract sub-widgets into feature `widgets/` folders. Avoid `dynamic` wherever typed models apply.
5. **EXECUTE COMPLETELY**: Build all 9 phases sequentially from infrastructure through verification tests and final builds. Do not stop midway to ask permission.

---

## 2. ULTRA-SIMPLE, SILKY-SMOOTH FLUTTER ENGINE LOADING PAGE (WEB SPLASH)

The user explicitly requires a **very simple, attractive, seamless loading screen** displayed instantly while the Flutter Web engine (`CanvasKit`/`Wasm` + `main.dart.js`) downloads and boots.

Implement this **pure HTML/CSS/JS** preloader (zero JS frameworks, zero external CDN requests before first paint, `< 10KB` total so it paints in `< 100ms`):

### Visual Layout (`web/index.html` + `web/splash.css`)
- **Background**: Full-viewport crisp canvas (`100dvh`, `overflow: hidden`) matching Flutter's exact opening background (`#F8FAFC` light / `#070B14` dark). A subtle single diffused radial aura (`Cherenkov Blue 10%` → `Quantum Violet 6%` → transparent) sits behind the center — keep it minimal, calm, and high-craft (NO cluttered spinners, NO boxes, NO heavy walls of text).
- **Zero-Flash Theme & Locale Sync (`splash.js` inline in `<head>`)**:
  - Read `localStorage.getItem('inso_theme')` (fallback: `window.matchMedia('(prefers-color-scheme: dark)')`) and set `<html data-theme="dark|light">` **before body paints**.
  - Read `localStorage.getItem('inso_locale')` (fallback: `navigator.language.startsWith('ar') ? 'ar' : 'en'`) and set `<html lang dir>`.
- **Centered Focal Cluster** (clean vertical stack, generous whitespace):
  1. **Brand Mark (Inline SVG, `76×76px`)**: Minimal geometric glowing nucleus dot surrounded by 2 tilted elliptical orbital paths stroked with linear gradient `#0057FF → #06B6D4 → #7C3AED`, smoothly rotating (`8s` & `12s` counter-rotation on GPU `transform`) with one tiny orbiting electron bead. Respect `prefers-reduced-motion` (static crisp glow instead of spinning).
  2. **Brand Wordmark**: Single clean wordmark matching `app_config.dart` (e.g., `INSO Forge`) in clean system-ui stack (`Cairo`/`Tajawal` fallback or crisp clean sans) — subtle fade-in.
  3. **Engaging Dynamic Status Line**: Short, warm, smooth cross-fading captions cycling every `2.6s` (strictly honest initialization phrases — zero fake percentages or fake content):
     - **AR**: `"نُهيّئ محرك المحاكاة والمعادلات..."` → `"نُعدّ مختبرك النووي التفاعلي..."` → `"دقة التحليل تبدأ بعد لحظات..."` → `"خطوتك الأولى نحو القمة..."`
     - **EN**: `"Calibrating the simulation engine..."` → `"Preparing formulas & virtual labs..."` → `"Precision training starts in a moment..."` → `"Almost ready for liftoff..."`
  4. **Hairline Gradient Progress Bar (`180px` wide × `3px` high, rounded pill)**: Smooth indeterminate/staged luminous bar progressing genuinely through bootstrap milestones (`0% → 28%` downloading bootstrap, `→ 62%` loading Flutter engine/runtime, `→ 88%` initializing app workspace, `→ 100%` first frame painted!).
- **Lifecycle Hooks (`web/flutter_bootstrap.js`)**:
  - Follow modern Flutter Web `{{flutter_js}}` + `{{flutter_build_config}}` loader API inside `web/flutter_bootstrap.js`.
  - Advance splash stages cleanly via `onEntrypointLoaded(engineInitializer)` → `setStage(0.62)` → `await engineInitializer.initializeEngine()` → `setStage(0.88)` → `await appRunner.runApp()`.
  - Listen for `window.addEventListener('flutter-first-frame', ...)`: immediately drive progress bar to `100%`, wait `180ms` for visual polish, apply `.splash--exit` (`opacity: 0; transform: scale(1.025); transition: 420ms cubic-bezier(0.22, 1, 0.36, 1)`), and remove the `#inso-splash` node from the DOM after `transitionend` so zero pointer events or GPU layers remain.
- **Resilience & Error States**:
  - **Slow connection hint**: After `10s`, softly fade in a quiet secondary line (`"يستغرق التحميل وقتاً أطول من المعتاد بسبب الشبكة..."` / `"Taking slightly longer on your connection..."`).
  - **Timeout (`30s`) or load error**: Replace the pulsing line with a clear error message + minimal styled **"Reload / إعادة المحاولة"** button (`location.reload(true)`).
  - **`<noscript>` block**: Clean centered message asking to enable JavaScript.
- **Zero-Jank Handoff into Flutter**: Inside `apps/inso_app`, paint the exact matching `#F8FAFC`/`#070B14` scaffold on initial auth-check frame so HTML splash → Flutter frame 1 → route transition is completely invisible and silky smooth.

---

## 3. VISUAL DESIGN SYSTEM ("SCIENTIFIC PRECISION MEETS LUMINOUS COLOR")

- **Light Mode (default)**: Pearl/white canvas `#F8FAFC → #FFFFFF`, glass cards `rgba(255,255,255,0.78)` with `ImageFilter.blur(sigmaX: 16, sigmaY: 16)` (wrapped selectively inside `ClipRRect` — never apply heavy blur to dozens of scrolling list tiles at once for 60fps Web performance!), hairline borders `rgba(15,23,42,0.07)`, diffused ambient shadow.
- **Dark Mode**: Obsidian `#070B14`, glass card `rgba(15,23,42,0.72)`, hairline `rgba(148,163,184,0.14)`.
- **Brand Signature Gradient**: Cherenkov Blue `#0057FF` → Electric Cyan `#06B6D4` → Quantum Violet `#6D28D9` (reserved for hero display highlights, primary CTAs, active rings, progress accents, and AI orb).
- **Semantic Accents**: Theory `#2563EB` · Virtual Lab `#0891B2` · AI/Isotopes `#7C3AED` · Caution/Timer ≤20%/SigFigs `#D97706` · Validated/Mastery `#059669` · Error/Timer ≤5% `#E11D48`.
- **Typography**: `Cairo` (AR display) + `IBM Plex Sans Arabic` (AR body) | `Space Grotesk` (EN display) + `Plus Jakarta Sans` (EN body) | `JetBrains Mono` with `FontFeature.tabularFigures()` for timers, counters, and tables.
- **Motion**: Spring/cubic-ease transitions (`220–420ms`), hover micro-lifts (`scale 1.02`) on desktop, smooth animated numeric counters, strictly honoring `MediaQuery.disableAnimationsOf(context)`.

---

## 4. CORNER SCREEN-AWARE AI ASSISTANT (EXACT SPECIFICATION)

Render inside the global `MaterialApp.router` `builder` overlay so it persists smoothly across route transitions without losing conversation state. Hide ONLY when user clicks minimize/dismiss or on the pure printing stylesheet view.

### Placement & Dynamic Language Flipping
- Fixed circular launcher orb (`56×56px`, `bottom: 24px` + safe area, highest z-order in app `Stack`):
  - **Arabic (`RTL`)**: **`bottom-left`** (`PositionedDirectional(bottom: 24, start: ...)`? **Be exact!** In `RTL`, `end` is **left** and `start` is **right**! Confirm: `Directionality.of(context) == TextDirection.rtl ? Positioned(left: 24, bottom: 24, ...) : Positioned(right: 24, bottom: 24, ...)` — ALWAYS **left** in Arabic and **right** in English!).
- **Orb Visual**: Spherical glass gradient button (Cherenkov Blue → Cyan → Quantum Violet rim highlight), delicate animated inner orbital SVG/`CustomPainter` ring, soft shadow, hover scale `1.07`, tooltip `"اسأل المساعد الذكي (Ctrl+J)"` / `"Ask AI Tutor (Ctrl+J)"`. Shortcut `Ctrl/Cmd + J` toggles open/close globally.

### Smooth In-Corner Morph Expansion
- Tapping the orb morphs smoothly **anchored at that exact corner** (`AnimatedContainer` / `TweenAnimationBuilder` with smooth spring/ease curve — NEVER hijacks fullscreen on desktop!):
  - **Desktop Compact**: `400px` wide × `min(620px, screenHeight - 96px)` high, `borderRadius: 24px`, glass backdrop, crisp hairline border, ambient shadow.
  - **Desktop Wide Toggle**: expands cleanly to `560px × 84%` viewport height.
  - **Mobile (`width < 640`)**: sleek draggable bottom sheet (`88%` height).
- **Panel Anatomy**:
  1. **Header**: Branded orb avatar, active mode pill (`Socratic Tutor` / `Lab Coach` / `Platform Help` / `Admin Copilot`), **New Chat**, History drawer toggle, Expand/Restore toggle, Close (`×`).
  2. **Context Attachment Strip** (directly above composer for full user trust):
     - Active route chip (e.g., `Lab: Attenuation` / `Problem: <title>`).
     - **"Send Screen Snapshot"** toggle switch (`OFF` until explicit 1-time consent prompt OR clear visible opt-in toggle remembered in preferences).
     - Clickable mini thumbnail preview of captured screen (tap to inspect zoomed before sending, `×` to drop snapshot for this single turn).
     - Redaction tooltip badge: *"Passwords & sensitive fields are masked automatically"*.
  3. **Message Feed**: Streaming SSE markdown + **bidi-isolated `SmartMathText`** bubbles, copy-code button, animated thinking orbital dots, thumbs up/down feedback, **"Save to Notes"** button on student pages.
  4. **Route-Aware Quick Action Chips**:
     - Problem page: *"Give me a gentle hint"* / *"Check my units"* / *"Explain my error tag"*.
     - Virtual Lab page: *"Why is my χ² high?"* / *"Check my slope units"* / *"Explain Poisson noise"*.
     - Learn page: *"Simplify this section"* / *"Quiz me quickly"*.
     - Admin Import page: *"Explain this validation error"* / *"Suggest JSON fix"*.
  5. **Composer**: Auto-growing multiline input (`Enter` sends, `Shift+Enter` newline), image attach button, Send / Stop-streaming button, daily quota pill.

### Screen Context Capture (`RepaintBoundary`) + Security
- Wrap the main routed scaffold inside a `RepaintBoundary(key: aiCaptureBoundaryKey)` that sits **beneath** the AI overlay (so the widget never screenshots itself!).
- When snapshot is attached:
  1. Check if focus is currently on any password/payment input or widget wrapped in `AiRedactMask` — notify user & obscure or omit those bounding boxes on the exported bitmap (draw solid rounded dark redaction rectangles over recorded `RenderBox` rects!).
  2. Call `boundary.toImage(pixelRatio: safeRatio)` (targeting max width `1024px`), encode to compressed PNG/JPEG `< 350KB` inside an isolate/`compute` helper where supported so UI never freezes. Gracefully degrade to structured JSON context if Web renderer refuses canvas capture!
- **Structured Context JSON (`aiScreenContextProvider`)**: Every screen pushes `{ route, locale, roleMode, pageTitle, selectedText, entityType, entityId, visibleState }`. **Student Problem Mode NEVER transmits hidden answer keys!**
- **Backend Pipeline (`POST /api/ai/chat`)**: Rate-limit & enforce plan quota (`aiMessagesPerDay`, `aiVisionEnabled`), wrap screen text inside untrusted `<screen_context>` delimiters against prompt injection, stream SSE deltas from configured provider (`AI_PROVIDER`), log tokens/cost/feedback to `ai_usage_logs` (NEVER log raw screenshot bytes or API keys!), return graceful configuration notice if `AI_API_KEY` is blank.

---

## 5. ALL PRE-AUTH & PUBLIC ROUTES (DETAILED DESIGN)

Every public page shares:
- **Sticky Glass Top Navbar**: Geometric Orbital Logo + wordmark, links (`Syllabus`, `Virtual Lab`, `Pricing`, `About`, `Support`), `AR | EN` switcher, Light/Dark toggle, `Log in`, vibrant gradient `Get Started` pill CTA (mobile hamburger drawer).
- **Multi-Column Footer**: Brand summary, Product/Resources/Legal links, live **System Status dot** (real `GET /api/health` latency probe), locale & theme toggles.

1. **Landing Page (`/`) — Vibrant, High-Craft, Interactive First Impression**:
   - **Hero (Above Fold)**: Multi-layered soft atmospheric gradient mesh (`Cherenkov Blue`, `Electric Cyan`, `Quantum Violet`, gentle `Reactor Amber` highlight) behind a silky 60fps `CustomPainter` **Atomic Orbital & Wave-Field Canvas** with pointer parallax (wrapped in `RepaintBoundary`). Bold gradient-accented display headline highlighting **Theory (70%) + Experimental (30%)** mastery, bilingual RTL/LTR math, virtual labs, & corner AI coach. Primary vibrant CTA (`Start Free` → `/register`) + secondary glass CTA (`Try Virtual Lab` → scroll to `#live-lab` or `/app/lab`). Adjacent/layered glass hero visual housing a **REAL interactive mini Geiger-Attenuation preview** (choose Lead/Aluminum/Concrete, drag thickness slider, see real Beer-Lambert curve + Poisson tick jitter live — zero login!).
   - **Colorful Bento Grid (6 Capabilities)**: Virtual Lab (live mini chart), Multi-Part Adaptive Problems (hint-ladder preview), **Interactive Bilingual Math Demo** (tap `AR`/`EN` to watch $^{235}_{92}\text{U}$ remain LTR cleanly inside Arabic sentence!), Mistake Vault + SM-2 curve visual, Exam Simulator countdown ring, and **"Open AI Tutor Demo"** card that pops open the real corner AI orb!
   - **Interactive Exam Blueprint Split**: Segmented toggle smoothly animating between `70% Theory` and `30% Experimental` skill dimensions (pure methodology — zero fake problems!).
   - **Embedded Live Mini-Lab Sandbox (`#live-lab`)**: Pure-Dart interactive Attenuation & HVL mini-simulator right on the homepage (Poisson noise toggle, linearize $\ln(I-B)$ toggle, real slope $\mu$ & $R^2$ readout).
   - **Why Structured Prep Beats Scattered PDFs**: Clean honest feature comparison matrix.
   - **Live Pricing Teaser**: Loaded from `GET /api/plans` (honest config fallback display if Admin hasn't customized tiers yet).
   - **Honest FAQ Accordion** + **Vibrant Final CTA Gradient Banner**.
2. **About (`/about`)**: Learning philosophy (Socratic scaffolding, uncertainty-first lab thinking, active recall, bilingual access), 4 Engineering Pillars, Exam Weight SVG/CustomPainter diagram, Platform Roadmap loaded from `app_config.dart` (zero fake bios or metrics).
3. **Pricing (`/pricing`)**: Animated Monthly/Annual toggle (real computed % savings), dynamic DB tier cards (`Free Explorer`, `Pro Competitor`, `Coach / Team` defaults editable in Admin), sticky Comparison Matrix, Access Code / Coupon redemption guide (cardless regions friendly), Billing FAQ, Refund policy link.
4. **Support & Help Center (`/support`)**: Live searchable categorized FAQ tabs (`Getting Started`, `Virtual Lab`, `AI Assistant`, `Account & Security`, `Billing & Codes`, `Technical`), **Live System Status Card** probing `GET /api/health` (DB, Storage, AI Provider status, latency ms), **Real Support Ticket Form** (name, email, category, priority, subject, message, optional PNG/JPG/WebP screenshot < 5MB, honeypot + server rate limit → returns tracking number `INSO-XXXX` saved in Postgres and live in `/admin/tickets`).
5. **Syllabus Explorer (`/syllabus`)**: Visual topic map from `GET /api/syllabus` with live published lesson/problem counts (honest empty state when DB is empty; subtle `/admin/import` link visible only to Admins).
6. **Changelog (`/changelog`)**: Filterable release timeline (`Feature`, `Content`, `Lab`, `Fix`) from `GET /api/changelog` (honest empty state initially).
7. **Auth Pages (`/login`, `/register`, `/forgot-password`, `/reset-password`, `/verify-email`)**: Split-screen layout (luminous animated orbital card on start side, crisp form on end side, inline validation, password strength bar, caps-lock hint, rate-limit countdown, show OAuth buttons ONLY if env configured).
8. **Legal & Utility**: `/privacy` (explicit AI screen-capture consent, redaction, data export/deletion), `/terms`, `/refund-policy`, custom `404`, error boundary widget, and toggleable `/maintenance` gate from Admin Settings.

---

## 6. AUTHENTICATED STUDENT WORKSPACE (`/app/*`)

Responsive shell: Collapsible Sidebar (*Study*, *Practice & Lab*, *Diagnostics*, *Account*), Topbar with **`Ctrl/Cmd + K` Command Palette**, breadcrumbs, streak pill, notifications, locale/theme toggles, avatar menu, **Offline Banner** synced with Drift connectivity state.

1. **Dashboard (`/app`)**: Welcome card, daily streak & study minutes ring, topic mastery chart (real DB aggregates), due SM-2 review count, Continue Studying card, **Quick Launch Virtual Lab** tiles (always live!), recent activity feed (honest empty states where no content exists yet).
2. **Study Library & Reader (`/app/learn`, `/app/learn/:slug`)**: Collapsible syllabus tree, diacritic-insensitive bilingual search, filters, optimal reading measure (`maxWidth: 740`), sticky dynamic Table of Contents, top reading-progress bar, `SmartMathText` + `SafeMarkdownView` (`<Callout>`, `<Figure>` with interactive zoom Lightbox modal, `<Spoiler>`), **text-selection floating action bar** (*"Ask AI"* / *"Save Note"*), bookmark, margin notes drawer, mark complete, Prev/Next lesson.
3. **Problem Bank & Workspace (`/app/problems`, `/app/problems/:slug`)**: Filter bar (`Theory`/`Experimental`, year, topic, difficulty `1–5`, status, bookmark). **Resizable Split-Pane Workspace** (desktop) / segmented tabs (mobile):
   - Statement pane: metadata badges, multi-part tabs `(a, b, c...)`, zoomable figures, **Scratchpad / Notes tab**.
   - Action pane: **Progressive Hint Stack** (`Hint 1 → 2 → 3 → Full Solution`, logging `hints_used`), **Smart Numeric + Unit + Sig-Fig Input** (validates tolerance % without spoiling answers, warns on unit mismatch), **Rubric Self-Grading Checkboxes** (auto-computes partial credit), **Error Tag Picker** (`unit_conversion`, `sig_figs`, `concept_gap`, `math_slip`, `uncertainty_error`, `background_missed`, `time_pressure`, `reading_error`), submit persists to `problem_attempts` AND auto-adds to **`mistake_vault` + `spaced_repetition_items` (SM-2)** when `selfScore < maxScore` OR `hintsUsed >= 2`.
4. **Virtual Physics Lab Suite (`/app/lab`) — 100% Pure Dart, LIVE DAY 1 WITH ZERO DB CONTENT**:
   - **Lab 1 — Radiation Attenuation & HVL**: Source presets (`Cs-137 0.662 MeV`, `Co-60 1.25 MeV`, `Am-241 59.5 keV`), absorbers (`Lead`, `Aluminum`, `Concrete`, `Water`), thickness `x`, counting time `t`, background `B` toggle, real **Poisson noise** (Knuth / Box-Muller sampling, $\sigma = \sqrt{N}$), **Record Reading** button → editable Data Table + **CSV export**, linearize $\ln(I-B)$ vs $x$, **Weighted Linear Regression** ($w_i = 1/\sigma_i^2$) with fitted slope/intercept/uncertainties, $R^2$, **reduced chi-squared ($\chi^2_{\text{red}}$)**, residuals subplot, Student Verification box (% error vs true $\mu$ & HVL).
   - **Lab 2 — Inverse Square Law**: Distance `d`, collimator mode, background toggle, $I$ vs $d$ & $I$ vs $1/d^2$ weighted fit + residuals.
   - **Lab 3 — Half-Life & Radioactive Decay**: $N_0$, preset/custom $T_{1/2}$, stochastic discrete time-bin counts, background toggle, $\ln(A)$ fit extracting $T_{1/2} \pm \sigma$.
   - **Lab 4 — Error Propagation & Uncertainty Calculator**: Custom **safe pure-Dart AST expression parser** (ZERO `eval`!), variables with `value ± uncertainty`, numerical central-difference partial derivatives $\sigma_f = \sqrt{\sum (\partial f/\partial x_i \cdot \sigma_{x_i})^2}$, variable contribution bar chart, strict 1–2 sig-fig uncertainty rounding.
   - **Lab 5 — Nuclear Units Converter & Searchable Physical Constants**: Bidirectional converters (`eV/keV/MeV/GeV/J`, `u/kg/MeV/c²`, `Bq/Ci`, `Gy/rad`, `Sv/rem`, `cm⁻¹/m⁻¹`) + searchable CODATA constants with 1-click copy (plain or LaTeX).
   - Save/Load Lab Sessions to Postgres + Drift offline sync.
5. **Exam Simulation Mode (`/app/exam`)**: Blueprint or custom builder, **Strict Linear Lock** (sequential forward-only) OR **Free Navigation** palette, fullscreen focus mode, countdown timer (Amber `<= 20%`, pulsing Crimson `<= 5%`), **auto-save snapshot every 10s** to Drift + Postgres with crash-recovery banner, Pre-Submit Checklist modal (*Units? Sig Figs? Background? Uncertainties?*), post-exam Diagnostic Report + rubric wizard + print view.
6. **Mistake Vault (`/app/mistakes`) & SM-2 Review Queue (`/app/review`)**: Filterable mistakes archive + retry + Resolve toggle; SM-2 runner with `Again / Hard / Good / Easy` updating `easeFactor`, `intervalDays`, `repetitions`, `nextReviewAt`.
7. **Analytics (`/app/analytics`)**: Mastery radar/bar matrix, Error-Tag donut, weekly study area chart, accuracy-vs-difficulty scatter, CSV/JSON export.
8. **Notes/Bookmarks (`/app/notes`), Billing/Coupons (`/app/billing`), Settings & Security (`/app/settings`)** (profile, locale/theme/font scale, AI preferences, password change, Active Sessions manager + revoke, optional TOTP 2FA scaffold, Export My Data JSON, Delete Account confirmation), **Cohort (`/app/cohort`)** (8-char invite code; `COACH` role views opt-in summaries only — never private AI chats).

---

## 7. HARDENED ADMIN CONSOLE (`/admin/*` INSIDE FLUTTER)

Role-gated in BOTH `GoRouter` AND **every** `/api/admin/*` Fastify route handler (`ADMIN`, `SUPER_ADMIN`, `EDITOR` permissions).

### Super-Admin Bootstrap (`npm run db:seed:admin`)
- Reads `ADMIN_EMAIL`, `ADMIN_PASSWORD`, `ADMIN_NAME` from `.env`.
- If `ADMIN_PASSWORD` is omitted in non-production, generates a 20-char CSPRNG password, hashes with Argon2id, upserts ONLY that single `SUPER_ADMIN` user (`mustChangePassword: true`), and **prints Email + Password ONCE in a clean boxed terminal banner** — never writes plaintext to repo files/logs/DB.
- Refuses blank password when `NODE_ENV=production`.
- Shows a crisp mandatory **"Change Default Password"** banner on first `/admin` login.

### All 10 Admin Modules
1. **Overview (`/admin`)**: Real-time KPIs (Users, Active 7d, Draft/Published Lessons & Problems, Open Tickets, AI Calls Today + Token Cost Est., Latest Ingestion Run), activity chart, quick links.
2. **Content Studio (`/admin/content`)**: Syllabus tree CRUD/reorder; Lesson split-pane editor (live `SmartMathText` RTL/LTR preview, media library insertion, Draft/Review/Published/Archived workflow, **Revision History diff & 1-click rollback**); Problem multi-part builder (`a/b/c`, hints, tolerance %, unit, sig-figs, rubric builder, figures, revisions); Exam Blueprints & Changelog CRUD.
3. **Vibe-Coding Content Importer (`/admin/import`)**: Drag-drop `.zip` content pack (or single `.json`/`.md` tester) → runs Stages 1–6 **Dry-Run** → displays crisp Diff Preview Table (`New`, `Updated`, `Skipped`, `Errors`, `Warnings` with exact file/field/KaTeX error message + sanitized image previews) → **"Commit Import"** runs Stages 7–8 atomically + full Ingestion Run History table.
4. **Media Library (`/admin/media`)**: Grid/list (`sha256`, MIME, dimensions, WebP size savings, reference count), bulk upload, copy canonical Markdown snippet, **Orphan Asset Cleaner** (deletes unreferenced assets after confirmation).
5. **Users & RBAC (`/admin/users`)**: Search/filter/paginate, role editor (`SUPER_ADMIN` protected), suspend/unsuspend, revoke active sessions, grant temporary plan, CSV export.
6. **Plans & Access Codes (`/admin/plans`)**: Full CRUD for `/pricing` tiers (prices, visibility, quotas, bilingual feature bullets) + **Coupon / License Code Generator** (prefix, granted plan, duration days, max uses, expiry, revoke, redemption log).
7. **Support Ticket Inbox (`/admin/tickets`)**: Filter status/priority/category, inspect ticket + attachment safely, workflow (`OPEN → IN_PROGRESS → WAITING → RESOLVED`), internal admin notes, reply trigger via `EmailAdapter`.
8. **AI Assistant Console (`/admin/ai`)**: Socratic prompt overrides, temperature/max-tokens, global vision toggle, marketing helper toggle, per-tier quota overrides, live provider status badge (no secrets leaked!), token/cost charts, feedback log review.
9. **Audit Logs (`/admin/audit`)**: Immutable chronological mutation log (`actorId`, `action`, `entityType`, `entityId`, `summaryJson`, `ipHash`, `userAgent`, `createdAt`) + filter + CSV export.
10. **Site Settings (`/admin/settings`)**: Maintenance mode toggle, public registration toggle, default locale, bilingual announcement banner bar, full PostgreSQL JSON export backup download.

---

## 8. 8-STAGE VIBE-CODING CONTENT INGESTION ENGINE (SHARED CORE)

Used identically by CLI (`content:validate`, `content:sync`) AND `POST /api/admin/import`:

### Pack Format (`content/packages/<pack-id>/`)
```text
manifest.json        # { packId, schemaVersion, packVersion, title:{ar,en}, description, author, tags[], minAppVersion }
syllabus.json        # Optional array of unit/topic upserts keyed by slug
lessons/<slug>.md    # YAML frontmatter + Markdown + KaTeX + relative `assets/...` links
problems/<slug>.json # Multi-part bilingual problem (prompts, hints, answer, tolerancePercent, unit, sigFigs, rubric, figures[])
assets/<file>        # Clean SVG, PNG, WebP, JPEG referenced strictly via relative `assets/...`
```

### Exact 8-Stage Algorithm (`services/api/src/lib/content-engine/ingest.ts`)
1. **Lock & Safe Unpack**: Acquire Postgres advisory lock (`pg_try_advisory_lock`). For ZIPs: max `500` entries, max `50 MB` uncompressed, max `25×` compression ratio (anti-zip-bomb), reject symlinks, enforce `path.resolve` prefix check (anti-zip-slip), ignore `__MACOSX`/`.DS_Store`.
2. **Schema + KaTeX + `flutter_math_fork` Parity Validation**: Validate all files via shared Zod schemas. Extract every `$...$` and `$$...$$` across both `ar`/`en` fields: run `katex.renderToString(expr, { throwOnError: true })` AND check against a **supported-macro allowlist** compatible with `flutter_math_fork` (e.g., `^{A}_{Z}\text{X}`, `\frac`, `\sqrt`, `\sum`, `\int`, `\ln`, `\exp`, `\pm`, `\times`, `\cdot`, `\sigma`, `\mu`, `\chi`, `\Delta`, `\approx`, `\leq`, `\geq`, `\to`, `\rightarrow`, `\mathrm`). Allow single-locale packs with `MISSING_LOCALE_TRANSLATION` warning (never crash!).
3. **Asset Verification, Sanitization & SHA-256 Deduplication**: Verify every referenced `assets/...` file exists (warn on unreferenced files). Sniff **magic bytes** (`PNG`/`JPEG`/`WebP`/`SVG` only). Sanitize SVGs strictly (strip `<script>`, `<foreignObject>`, `on*`, `javascript:`, external `href`/`url()`). Optimize rasters via `sharp` (max `1600px` WebP + `480px` thumb). Deduplicate via SHA-256 into `media_assets` via `StorageAdapter`.
4. **Safe AST Transform & Path Rewrite**: Validate only allowlisted custom tags (`Callout`, `Figure`, `UnitCheck`, `Spoiler`), rewrite `assets/...` → canonical `/api/media/<sha256>`.
5. **Referential Integrity & DAG Cycle Detection**: Validate `topicSlug` exists in DB or pack `syllabus.json`; validate all `prerequisiteSlugs` resolve; run **DFS cycle detection**; verify rubric sum equals `maxPoints` (if specified), `difficulty` in `1..5`, `tolerancePercent >= 0`.
6. **Canonical Hash Diffing (Idempotent!)**: `contentHash = SHA-256(stableCanonicalJSON(item + linkedAssetHashes))`. Match by immutable `slug`: absent → `CREATE`; matching hash → `SKIP`; changed hash → `UPDATE` (bump `version`, save previous snapshot to `content_revisions`, **strictly keep row UUID so student attempts/mistakes/notes/bookmarks never break!**).
7. **Atomic Transaction & Audit**: If `dryRun=true`, return full `IngestionReport` with zero writes. Else commit all DB writes inside one `db.transaction(...)`; log every run (success or failure) to `ingestion_runs`. Support `--status=draft` (default) or `--publish`.
8. **Arabic/English Search Index & Lock Release**: Populate normalized `search_text` (strip Arabic tashkeel `[\u064B-\u065F\u0670]`, `أ/إ/آ→ا`, `ة→ه`, `ى→ي`, unify Eastern digits + lowercase EN), bump server cache/ETag version, release advisory lock inside `finally`.

### Required CLI Scripts & Guide
- `npm run content:schemas` · `npm run content:new-pack -- <slug>` · `npm run content:validate -- [path]` · `npm run content:sync -- [path] [--dry-run] [--publish]`.
- Generate thorough `content/AI_CONTENT_GUIDE.md` documenting exact copy-paste templates (documentation only — zero seeded DB files!), nuclear notation rules, `flutter_math_fork` safe LaTeX subset, SVG light/dark hygiene, and validation commands.

---

## 9. BACKEND API CONTRACT (IMPLEMENT ALL ROUTES CLEANLY)

- **System**: `GET /api/health` (DB, Storage, AI status, latency ms, content version ETag).
- **Auth**: `POST /api/auth/register`, `POST /api/auth/login`, `POST /api/auth/logout`, `GET /api/auth/me`, `POST /api/auth/forgot-password`, `POST /api/auth/reset-password`, `POST /api/auth/verify-email`, `POST /api/auth/change-password`, `GET /api/auth/sessions`, `DELETE /api/auth/sessions/:id`, `DELETE /api/auth/account`, `GET /api/auth/export`.
- **Public**: `GET /api/site/config`, `GET /api/plans`, `GET /api/syllabus`, `GET /api/changelog`, `POST /api/support/tickets` (multipart optional attachment + honeypot + rate limit).
- **Study & Progress**: `GET /api/lessons`, `GET /api/lessons/:slug`, `POST /api/lessons/:id/progress`, `GET /api/problems`, `GET /api/problems/:slug`, `POST /api/problems/:id/attempts`, `GET /api/mistakes`, `PATCH /api/mistakes/:id`, `GET /api/review/due`, `POST /api/review/:id/rate`.
- **Labs, Exams, Analytics, Notes, Billing, Cohort**: `GET/POST/DELETE /api/labs/sessions`, `GET /api/exams/blueprints`, `POST /api/exams/sessions`, `GET/PATCH /api/exams/sessions/:id`, `POST /api/exams/sessions/:id/submit`, `GET /api/analytics/summary`, `GET /api/analytics/export`, `GET/POST/PATCH/DELETE /api/notes`, `GET/POST/DELETE /api/bookmarks`, `POST /api/billing/redeem`, `GET /api/billing/status`, `POST /api/webhooks/billing`, `POST /api/cohorts`, `POST /api/cohorts/join`, `GET /api/cohorts/:id/summary`.
- **AI & Media**: `POST /api/ai/chat` (SSE streaming, optional multipart/base64 image), `GET /api/ai/conversations`, `GET/DELETE /api/ai/conversations/:id`, `POST /api/ai/messages/:id/feedback`, `GET /api/media/:sha256` (strict `Content-Type`, `X-Content-Type-Options: nosniff`, `Content-Security-Policy: sandbox` on SVGs, `?thumb=1` support).
- **Admin (`/api/admin/*`, strict RBAC)**: `/overview`, `/syllabus` CRUD, `/lessons` CRUD + `/revisions` + `/rollback`, `/problems` CRUD + `/revisions` + `/rollback`, `/blueprints` CRUD, `/changelog` CRUD, `/import` (`dryRun=true|false` multipart ZIP), `/import/runs`, `/media` list + upload + `/orphans` cleanup, `/users` list + patch role/suspend + revoke sessions, `/plans` CRUD, `/codes` CRUD, `/tickets` list + patch + reply, `/ai/settings` + `/ai/usage`, `/audit`, `/settings` + `/backup`.

---

## 10. SECURITY & PRODUCTION CHECKLIST

1. Helmet / HTTP headers: strict CSP, `X-Frame-Options: DENY`, `X-Content-Type-Options: nosniff`, `Referrer-Policy: strict-origin-when-cross-origin`, HSTS in production.
2. CORS explicitly configured with `credentials: true` and `ALLOWED_ORIGINS` env list (never `*` with credentials!).
3. Server-side RBAC helper executed at the top of EVERY protected route — never trust client route guards alone.
4. Parameterized Drizzle queries only; Zod validate every body/query/param; zero `eval()`/`new Function()` in Uncertainty Calculator (pure-Dart AST parser!).
5. Magic-byte upload check, ZIP bomb/slip defense, SVG script/URI stripping, sandboxed SVG media header.
6. Sliding-window rate limits on `/auth/*`, `/ai/chat`, `/support/tickets`, `/billing/redeem`, `/admin/import`.
7. AI prompt-injection delimiters, redaction of passwords/tokens/`AiRedactMask`, zero secret leaks in logs or `/api/health`.

---

## 11. ENVIRONMENT VARIABLES (`.env.example`)

Document required vs optional clearly with safe local defaults:
- **Required**: `DATABASE_URL`, `SESSION_SECRET` (min 32 chars), `APP_BASE_URL`, `API_BASE_URL`, `ALLOWED_ORIGINS`, `NODE_ENV`, `PORT`.
- **Admin Bootstrap**: `ADMIN_EMAIL`, `ADMIN_PASSWORD` (required in prod; auto-generated & printed once in dev if blank), `ADMIN_NAME`.
- **Optional (graceful adapter fallbacks if unset)**:
  - AI: `AI_PROVIDER` (`openai-compatible`\|`gemini`\|`anthropic`), `AI_BASE_URL`, `AI_API_KEY`, `AI_MODEL`, `AI_VISION_MODEL`.
  - Storage: `STORAGE_DRIVER` (`local`\|`s3`), `S3_ENDPOINT`, `S3_BUCKET`, `S3_ACCESS_KEY`, `S3_SECRET_KEY`, `S3_REGION`.
  - Email: `EMAIL_DRIVER` (`console`\|`smtp`\|`resend`), `SMTP_URL`, `RESEND_API_KEY`, `EMAIL_FROM`.
  - Billing: `BILLING_DRIVER` (`manual`\|`stripe`), `STRIPE_SECRET_KEY`, `STRIPE_WEBHOOK_SECRET`.

---

## 12. STRICT EXECUTION ORDER (FOLLOW PHASES 1 → 9)

Execute sequentially, verifying compilation after each major phase:
1. **Phase 1 — Workspace & DB Schema**: Root scripts, `docker-compose.yml`, `.env.example`, Nginx SPA config, complete Drizzle schema + migrations, `seed-admin.ts`.
2. **Phase 2 — Core API & Security**: Fastify server, Argon2id dual-transport auth, RBAC guards, rate limiter, `/api/health`, `/api/media/:sha256`, Storage/Email/Billing/AI adapters.
3. **Phase 3 — 8-Stage Content Engine & CLI**: Zod schemas, KaTeX + `flutter_math_fork` parity gate, SVG sanitizer, `sharp` optimizer, diff/revision/cycle engine, CLI scripts, `content/_schema/*.json`, `content/AI_CONTENT_GUIDE.md`.
4. **Phase 4 — Flutter Shell, Local Fonts & Ultra-Simple Web Splash**: `apps/inso_app`, local bundled fonts in `assets/fonts/`, `web/index.html` + `splash.css` + `splash.js` + `flutter_bootstrap.js`, `app_config.dart`, Theme (Light/Dark), AR/EN i18n, `SmartMathText`, `EmptyState`, Drift DB, Dio client, GoRouter.
5. **Phase 5 — Pre-Auth Pages & Auth Flows**: Stunning Landing (`/`) with animated canvas & live mini-lab, `/about`, `/pricing`, `/support`, `/syllabus`, `/changelog`, `/login`, `/register`, forgot/reset/verify, legal, 404, maintenance.
6. **Phase 6 — Corner Screen-Aware AI Assistant**: Persistent overlay orb (left in AR / right in EN), smooth corner morph, `RepaintBoundary` capture + `AiRedactMask`, SSE streaming, quick chips, history, server quotas & guardrails.
7. **Phase 7 — Virtual Labs & Student Platform**: Pure-Dart engines (all 5 live labs + safe AST uncertainty parser), Dashboard, Learn Reader, Split-Pane Problems + Rubric + Mistake Vault, SM-2 Review, Exam Simulator (Linear Lock + 10s autosave), Analytics, Notes, Billing, Settings, Cohort.
8. **Phase 8 — Admin Console (`/admin/*`)**: All 10 desktop-responsive management modules wired to live `/api/admin/*` endpoints including drag-drop ZIP Content Importer diff UI.
9. **Phase 9 — Automated Verification & Final Handoff**:
   - **Backend (`vitest`)**: 8-stage ingestion (schema, broken KaTeX, unsupported `flutter_math_fork` macro, SVG XSS strip, zip-slip reject, cycle detection, idempotent `CREATE→SKIP→UPDATE`), RBAC denial, rate limiter, Arabic normalizer.
   - **Flutter (`flutter test`)**: `SmartMathText` RTL/LTR nuclear isotopes (`$^{235}_{92}\text{U}$`), Beer-Lambert & Weighted Linear Regression accuracy, Poisson noise bounds, safe AST uncertainty partial derivatives, unit conversions, SM-2 scheduling, sig-fig/tolerance grader.
   - Run & pass: `npm run typecheck`, `npm run lint`, `npm run test`, `dart analyze`, `flutter test`, and `flutter build web` (fixing every error until green).
   - Output concise final handoff with exact boot commands, **`npm run db:seed:admin` instruction**, required vs optional `.env` table, Vibe-Coding content-pack workflow, Nginx deployment note, verification results, and explicit confirmation of **ZERO mock educational content seeded**.