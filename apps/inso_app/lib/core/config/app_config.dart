abstract final class AppConfig {
  static const brand = 'INSO Forge';
  static const apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:8787',
  );
  static const editions = [2024, 2025, 2026, 2027];
}
