# INSO Forge — Content Plan / مخطط محتوى المنصة

> Based on the official INSO syllabus (7 domains) + the 65 source files in `telegram-channel/` (138 MB).
> INSO Forge is an independent platform by a 2025 INSO bronze medalist, not an official INSO programme.
> Exam format: theoretical test (3–4 questions, 4–5 h) + experimental/practical test (1–2 lab tasks, 4–5 h).

## How content is organised / كيف ينظم المحتوى
- Every lesson exists in Arabic + English (`content/templates/lesson.md`), with LaTeX, callout cards, a worked example, traps, and a closing check.
- Free plan: `sample-` lessons only. Paid plans: full lessons, problems, exams, labs, documents, AI guidance.
- Each unit ends with: concept questions, olympiad problems (hint ladders), and a timed mini-exam.
- Source files below are raw material to rewrite into lessons — never published as-is.

---

## Unit 0 — Foundations / الأساسيات (6 lessons)
| # | Lesson | Description |
|---|--------|-------------|
| 0.1 | SI units & nuclear quantities | Bq, Gy, Sv, eV conversions without errors |
| 0.2 | Maths toolkit | Logs, exponentials, graphs, linearization |
| 0.3 | Statistics & uncertainty | Mean, SD, error propagation, significant figures |
| 0.4 | Electrostatics refresher | Fields, potential, charged-particle motion |
| 0.5 | Magnetism refresher | Lorentz force, circular motion, mass spectrometers |
| 0.6 | Special relativity essentials | E=mc², relativistic momentum/energy for decay problems |
Sources: SI guide, Maths&Stat 1–4, الوحدة 3 الرياضيات, كهرباء ساكنة, مغناطيسية, النسبية الخاصة (9 files)

## Unit 1 — Atomic & Nuclear Structure / بنية الذرة والنواة (8 lessons)
| # | Lesson | Description |
|---|--------|-------------|
| 1.1 | Inside the atom | Protons, neutrons, electrons; sizes and masses |
| 1.2 | Atomic models | Historical development to Bohr and beyond |
| 1.3 | Atomic electrons | Shells, energy levels, characteristic X-rays |
| 1.4 | The nucleus | Radius, density, nuclear forces |
| 1.5 | Isotopes, isobars, isotones | Chart of nuclides, stability valley |
| 1.6 | Nuclear mass & binding energy | Mass defect, binding curve, liquid-drop model |
| 1.7 | Periodic table & chemistry link | Nuclear chemistry basics |
| 1.8 | Particle basics | Quark composition of nucleons |
Sources: 11 بنية الذرة, 12 الإلكترونات, 13 النواة, بنية المادة, الكيمياء النووية, نموذج القطرة, فيزياء الكم (7 files)

## Unit 2 — Radiation & Radioactivity / الإشعاع والتفكك الإشعاعي (12 lessons)
| # | Lesson | Description |
|---|--------|-------------|
| 2.1 | Types of radiation | α, β, γ, X-ray, neutron; ionizing vs non-ionizing |
| 2.2 | Radioactive decay law | Activity, decay constant, half-life, mean life |
| 2.3 | Alpha decay | Q-value, tunnelling idea, energy spectra |
| 2.4 | Beta decay | β±, electron capture, neutrino, endpoints |
| 2.5 | Gamma decay | Isomeric transitions, internal conversion |
| 2.6 | Decay chains | Parent/daughter, secular & transient equilibrium |
| 2.7 | Heavy charged particles in matter | Bethe formula, Bragg peak, range |
| 2.8 | Electrons in matter | Scattering, bremsstrahlung, range |
| 2.9 | Gamma interaction | Photoelectric, Compton (derivation), pair production, attenuation |
| 2.10 | Neutron interaction | Scattering, moderation, capture, cross sections |
| 2.11 | Dose quantities | Exposure, absorbed/equivalent/effective dose |
| 2.12 | Biological effects | Deterministic vs stochastic, dose limits |
Sources: 14 التفكك, الإشعاع المؤين, interaction 2–5, علاقة بيث ×2, كومبتون, 01–02 dosimetry (11 files)

## Unit 3 — Detectors & Measurement / الكواشف والقياس (8 lessons) — practical core
| # | Lesson | Description |
|---|--------|-------------|
| 3.1 | Gas detectors | Ionization chamber, proportional, Geiger–Müller |
| 3.2 | Scintillation detectors | NaI, photomultiplier, energy spectra |
| 3.3 | Semiconductor detectors | HPGe, resolution, calibration |
| 3.4 | Neutron detectors | BF₃, He-3, moderation counters |
| 3.5 | Track & emulsion detectors | Nuclear emulsions, solid-state tracks |
| 3.6 | Thermoluminescent dosimeters | TLD principle and personal monitoring |
| 3.7 | Counting statistics | Poisson, background subtraction, dead time |
| 3.8 | Calibration & lab technique | Efficiency, geometry, error budget |
Sources: الكواشف وتقنيات القياس 2026, كواشف أخرى/نيترونات/مستحلبات/تألق حراري/أثر نووي, 03–04 monitoring/calibration (8 files)

## Unit 4 — Fission, Fusion & Reactors / الانشطار والاندماج والمفاعلات (9 lessons)
| # | Lesson | Description |
|---|--------|-------------|
| 4.1 | Nuclear reactions & Q-value | Thresholds, conservation laws |
| 4.2 | Fission mechanism | Fragments, neutrons, energy release |
| 4.3 | Chain reaction | Multiplication, criticality, four-factor formula |
| 4.4 | Moderation & neutron cycle | Spectra, scattering, control rods |
| 4.5 | Reactor types & components | PWR/BWR idea, coolant, containment |
| 4.6 | Controlled fission | Power, burnup, fuel utilization (2025 Q5 style) |
| 4.7 | Uranium & fuel cycle | Enrichment, isotope separation, waste |
| 4.8 | Fusion | Lawson idea, stellar fusion, tokamak basics |
| 4.9 | Stars | Formation, life, death, nucleosynthesis |
Sources: 21 اليورانيوم, 22 المفاعلات, 23 الانشطار المراقب, 24 الاندماج (4 files)

## Unit 5 — Environment & Dating / البيئة والتأريخ (5 lessons)
| # | Lesson | Description |
|---|--------|-------------|
| 5.1 | Natural radioactivity | Cosmic vs terrestrial, radon |
| 5.2 | Background dose | Calculating annual natural exposure |
| 5.3 | Human-made sources | Tests, accidents, fallout |
| 5.4 | Radiometric dating | Carbon-14 and other clocks |
| 5.5 | Environmental monitoring | Sampling, tracers in water/soil |
Sources: 05 Exposures, 06 Internal dose case study (2 files) + new writing needed

## Unit 6 — History / تاريخ العلوم النووية (4 lessons)
| # | Lesson | Description |
|---|--------|-------------|
| 6.1 | Pioneers | Becquerel, Curies, Rutherford, Chadwick, Fermi |
| 6.2 | Early applications | X-rays in medicine, first reactors |
| 6.3 | IAEA & peaceful use | Role, safeguards, INSO itself |
| 6.4 | Major incidents | Causes and consequences, honestly |
Sources: محاضرة تعريف بالأولمبياد, Olympiad-1 (2 files) + new writing needed

## Unit 7 — Risks, Safety & Protection / المخاطر والسلامة (6 lessons)
| # | Lesson | Description |
|---|--------|-------------|
| 7.1 | Protection principles | Justification, optimization, dose limits |
| 7.2 | Time, distance, shielding | Inverse-square + attenuation calculations |
| 7.3 | ALARA in practice | Workplace design, monitoring |
| 7.4 | Radioactive waste | Classification, storage, disposal |
| 7.5 | Emergencies | Response planning, communication of risk |
| 7.6 | Safety culture | Human factors, security |
Sources: 05–06 protection files shared with Unit 5 + new writing needed

## Unit 8 — Applications / التطبيقات (7 lessons)
| # | Lesson | Description |
|---|--------|-------------|
| 8.1 | Nuclear energy | Electricity, heat, propulsion |
| 8.2 | Medical diagnosis | X-ray, CT, PET/SPECT tracers |
| 8.3 | Radiotherapy | Dose planning idea, proton therapy |
| 8.4 | Isotope production | Reactors/cyclotrons, generators |
| 8.5 | Industry | NDT, gauges, polymer modification, H₂ |
| 8.6 | Agriculture & food | Mutation breeding, irradiation, sterile insects |
| 8.7 | Sterilization & environment | Medical/food sterilization, water tracing |
Sources: 01 مقدمة, 1- Introduction (2 files) + new writing needed

## Virtual Labs / المختبرات الافتراضية (5, already built)
Attenuation · Inverse-square · Half-life · Uncertainty · Units/constants — each: measure → analyse → conclude, beginner + advanced mode.

## Problems & Exams / المسائل والامتحانات
- Past-paper bank: 2024 Q5 (Ar/En + solution), 2025 Q2–Q5, solutions Q21/Q22/Q3/Q4/Q5, Saudi theoretical (Ar/En), official theory instructions + problems (En) — 14 files, rewritten as interactive problems with hint ladders, not raw PDFs.
- حل مسألة النووية-2026, 2024 حل المسألة الخامسة, وظيفة 1 — worked-example material (3 files).
- Target: 8 unit mini-exams + 4 full mock exams (theory 4–5 h + practical) before launch.

## Totals / المجاميع
- Lessons: 65 planned (6+8+12+8+9+5+4+6+7) × 2 languages
- Source files mapped: 65 in telegram-channel/ (58 teaching + 14 exam/solution, some shared)
- Gaps to write fresh: Units 5–8 applications/history/safety (source-light)
- Excluded by syllabus: nuclear shell model detail, advanced QM, exotic radiation, detailed Compton calculations, reactor thermodynamics/core neutronics detail

---

## Production plan — 300 files in 6 sections / خطة الإنتاج: 300 ملف في 6 أقسام

The 65 telegram-channel files are RAW material. Each is converted into the platform format
(lesson / question set with detailed explanations / comprehensive problem / exam / lab sheet),
bilingual Arabic + English. Target ≈ 300 files total.

| Section | Units | Lessons | Question sets | Problems | Exams/labs | Total |
|---------|-------|---------|---------------|----------|------------|-------|
| 1. Foundations & Structure | 0–1 | 14 | 14 | 10 | 4 | 42 |
| 2. Radiation & Decay | 2 | 12 | 12 | 14 | 6 | 44 |
| 3. Detectors & Measurement | 3 | 8 | 8 | 10 | 8 | 34 |
| 4. Fission, Fusion & Reactors | 4 | 9 | 9 | 14 | 5 | 37 |
| 5. Environment, History, Safety | 5–7 | 15 | 12 | 10 | 4 | 41 |
| 6. Applications & Exam Bank | 8 + past papers | 7 | 10 | 30 | 12 | 59 |
| Cross-cutting: glossaries, formula sheets, mock exams, lab sheets | — | — | — | — | — | 43 |
| **Total** | | **65** | **65** | **88** | **39** | **300** |

### Workflow per section / سير العمل لكل قسم
1. Extract raw text/figures from source files (PPT/PDF/DOC) — never publish raw.
2. Rewrite into platform templates: lesson.md, question.md (detailed explanations), problem.json (hint ladders + rubric), exam.md.
3. Bilingual AR/EN, LaTeX, callout cards; validate with content commands; publish to local preview.
4. Razan reviews scientific accuracy section by section before the next section starts.

## Design & platform decisions (2026-12-27, approved by Razan)
- Model lesson v2 (binding energy, Arabic) APPROVED as writing standard: long, human, detailed, single-language files, no cross-section leakage.
- Remaining ~40 Section-1 files to be generated in that style ONLY after Razan directs start.
- File design: strong present color distribution without distraction, decorative frame (files will be downloadable).
- Platform: white background with vivid elegant colors instead of current design.
- Text selection in platform: user selects phrase -> save as note (AI-organized) + ask AI about it directly.
- Proton Pass autofill on login FAILED (login itself works) — fix required.
- Equations: much is not real LaTeX; fix rendering and increase display size (currently too small).
