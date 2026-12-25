import 'package:flutter_riverpod/flutter_riverpod.dart';

final aiContextProvider =
    NotifierProvider<AiContextController, AiScreenContext>(
      AiContextController.new,
    );

class AiScreenContext {
  const AiScreenContext({
    this.route = '/',
    this.locale = 'en',
    this.roleMode = 'student',
    this.pageTitle,
    this.selectedText,
    this.entityType,
    this.entityId,
    this.visibleState = const {},
  });

  final String route, locale, roleMode;
  final String? pageTitle, selectedText, entityType, entityId;
  final Map<String, Object> visibleState;

  bool get restricted =>
      RegExp(r'(^|/)(problems|exam)(/|$)').hasMatch(route) ||
      const {'problem', 'exam'}.contains(entityType);

  bool get imageAllowed =>
      !restricted &&
      !RegExp(
        r'(^|/)(login|register|reset-password|forgot-password|change-password|verify-email|admin|support|billing|settings|notes|account|cohort)(/|$)',
      ).hasMatch(route);

  Map<String, Object> toJson() => {
    'route': route,
    'locale': locale,
    'roleMode': roleMode,
    'entityType': ?entityType,
    'entityId': ?entityId,
    if (!restricted && pageTitle != null) 'pageTitle': pageTitle!,
    if (!restricted && selectedText != null) 'selectedText': selectedText!,
    if (!restricted && visibleState.isNotEmpty)
      'visibleState': Map.fromEntries(
        visibleState.entries.where(
          (item) => !RegExp(
            'answer|solution|rubric|password|token|secret',
            caseSensitive: false,
          ).hasMatch(item.key),
        ),
      ),
  };
}

class AiContextController extends Notifier<AiScreenContext> {
  @override
  AiScreenContext build() => const AiScreenContext();

  void publish(AiScreenContext context) => state = context;
}

final aiOpenProvider = StateProvider<bool>((ref) => false);
