abstract final class AppConfig {
  static const brand = 'INSO Forge';
  static const apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:8787',
  );
  static const roadmap = [
    (
      en: 'Available: public attenuation mini-lab and bilingual access',
      ar: 'متاح: مختبر التوهين المصغّر والوصول بلغتين',
    ),
    (
      en: 'Planned: full lab suite, study workspace, and guided review',
      ar: 'قيد التخطيط: مختبرات كاملة ومساحة دراسة ومراجعة موجّهة',
    ),
    (
      en: 'Planned: optional AI tutoring and editorial tools',
      ar: 'قيد التخطيط: مساعد تعليمي اختياري وأدوات التحرير',
    ),
  ];
  static const editions = [2024, 2025, 2026, 2027];
}
