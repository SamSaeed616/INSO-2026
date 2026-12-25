# INSO Forge owner guide | دليل مالك المنصة

## URLs and startup | الروابط والتشغيل

| Service / الخدمة | URL / الرابط |
| --- | --- |
| Source / الشفرة المصدرية | <https://github.com/SamSaeed616/INSO-2026> |
| GitHub Pages preview / معاينة الواجهة | <https://samsaeed616.github.io/INSO-2026/> (available after deployment / متاحة بعد النشر) |
| Local web / واجهة التطوير | <http://localhost:8080> |
| Local API health / حالة الواجهة البرمجية | <http://localhost:8787/api/health> |
| Full production app / التطبيق الكامل | Your configured HTTPS domain / نطاق HTTPS الذي تضبطه |

**Local:** Install Node.js 22+, PostgreSQL 16 (or Docker Compose), and Flutter 3.41.6 or compatible. From the repo root, run `npm ci`, copy `.env.example` to a private `.env`, set a random `SESSION_SECRET` and local DB/admin settings, then start PostgreSQL (`docker compose up -d postgres` for Compose).

**محليًا:** ثبّت المتطلبات، ثم شغّل `npm ci` وانسخ `.env.example` إلى ملف `.env` خاص. اضبط سر الجلسة وإعدادات قاعدة البيانات والمسؤول، ثم شغّل PostgreSQL. نفّذ التهيئة أدناه قبل تشغيل الخادم.

```sh
# Repo root / جذر المشروع
npm run db:migrate
npm run db:seed:admin
npm run api:dev
```

```sh
# Second terminal / نافذة طرفية ثانية
cd apps/inso_app
flutter pub get
flutter run -d chrome --web-hostname localhost --web-port 8080
```

**Production / الإنتاج:** Follow [DEPLOY.md](DEPLOY.md) for host overrides, private settings, the release web artifact, HTTPS, and database initialization. Run `docker compose --profile prod up -d --build` from the repo root after preparing the host. Verify `/api/health` before opening traffic. اتّبع دليل النشر لتجهيز المضيف وبناء الواجهة وضبط HTTPS، ثم تحقّق من حالة الخادم قبل فتحه للزوار.

## Admin bootstrap and sign-in | تهيئة المسؤول وتسجيل الدخول

Set `ADMIN_EMAIL`, `ADMIN_NAME`, and `ADMIN_PASSWORD` privately before seeding. The seed creates a verified `SUPER_ADMIN`. Sign in at `/login`, change the initial password when prompted, then open `/admin`. Rerunning the seed resets the matching admin password and revokes existing sessions. In development, regular sign-ups with `EMAIL_DRIVER=console` get a verification link in the API terminal; open it privately before signing in. Production needs a real email adapter for verification and recovery.

اضبط بيانات المسؤول بشكل خاص قبل التهيئة. ينشئ الأمر حساب مسؤول موثّقًا؛ سجّل الدخول من `/login` وغيّر كلمة المرور الأولية عند الطلب ثم افتح `/admin`. إعادة التهيئة تغيّر كلمة مرور المسؤول المطابق وتلغي جلساته. للحسابات العادية أثناء التطوير، افتح رابط التحقق من طرفية الخادم عند استخدام `EMAIL_DRIVER=console`؛ في الإنتاج اضبط مزوّد بريد فعليًا.

## Admin routes | مسارات الإدارة

| Route | Purpose / الوظيفة |
| --- | --- |
| `/admin` | Overview / نظرة عامة |
| `/admin/import` | Validate and import packs / التحقق من الحزم واستيرادها |
| `/admin/syllabus` | Syllabus / المنهج |
| `/admin/lessons` | Lessons / الدروس |
| `/admin/problems` | Problems / المسائل |
| `/admin/exams` | Exams / الاختبارات |
| `/admin/media` | Media / الوسائط |
| `/admin/tickets` | Support tickets / طلبات الدعم |
| `/admin/users` | Users / المستخدمون |
| `/admin/billing` | Billing / الفوترة |
| `/admin/changelog` | Changelog / سجل التغييرات |
| `/admin/ai` | AI settings / إعدادات الذكاء الاصطناعي |
| `/admin/site` | Site settings / إعدادات الموقع |
| `/admin/audit` | Audit log / سجل التدقيق |

## Author and upload a pack | تأليف حزمة ورفعها

1. `npm run content:new-pack -- <slug>` creates a scaffold in `content/packages/<slug>/`. Author real material using `content/_schema/`. أنشئ الهيكل وأضف المحتوى الفعلي وفق المخططات.
2. With a migrated authoring DB and writable storage, run `npm run content:validate -- content/packages/<slug>` and fix reported errors. تحقّق من الحزمة وأصلح الأخطاء.
3. ZIP the **contents** of the pack with `manifest.json` at the ZIP root (max 50 MiB). ضع ملف البيان في جذر الأرشيف، لا داخل مجلد إضافي.
4. In `/admin/import`, use **dry-run** first: it validates without importing. Review the report, then import as draft or publish with appropriate permissions. ابدأ بفحص تجريبي دون استيراد، ثم استورد كمسودة أو انشر وفق الصلاحيات.

## Backup and restore | النسخ الاحتياطي والاستعادة

- Stop API writes and run `./scripts/backup.sh`; keep a protected off-host copy of the archive from `backups/`. أوقف عمليات الكتابة واحفظ نسخة محمية خارج الخادم.
- With the API stopped and PostgreSQL running, restore a trusted archive into a fresh **unmigrated** database and empty upload storage: `./scripts/restore.sh <archive> --yes`. Match backup storage mode and verify before reopening traffic. استعد نسخة موثوقة إلى قاعدة جديدة دون ترحيلات ومخزن رفع فارغ، وتحقّق من البيانات قبل إعادة الخدمة. See [DEPLOY.md](DEPLOY.md#backup-and-restore) for details.

## GitHub Pages is a static preview | GitHub Pages معاينة ثابتة

Pages serves Flutter files only. Registration, login, database-backed content, uploads, and admin tools require the hosted API and PostgreSQL. Use the full production deployment for those features; the preview is not configured to call it.

تعرض GitHub Pages ملفات الواجهة فقط. يتطلب التسجيل وتسجيل الدخول والمحتوى المخزّن والرفع وأدوات الإدارة خادم API وقاعدة PostgreSQL؛ استخدم رابط التطبيق الكامل لهذه الميزات.
