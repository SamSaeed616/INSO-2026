abstract final class AppConfig {
  static const brand = 'INSO Forge';
  static const apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:8787',
  );
  static const roadmap = [
    (
      en: 'Available: bilingual lessons, problems, virtual labs, and exam training',
      ar: 'متاح: دروس ومسائل ومختبرات افتراضية وتدريب امتحانات بلغتين',
    ),
    (
      en: 'Growing: richer content packs and deeper guided review',
      ar: 'قيد التوسّع: حزم محتوى أغنى ومراجعة موجّهة أعمق',
    ),
    (
      en: 'Available: optional AI guidance and editorial tools',
      ar: 'متاح: إرشاد ذكي اختياري وأدوات تحرير',
    ),
  ];
  static const editions = [2024, 2025, 2026, 2027];
}
