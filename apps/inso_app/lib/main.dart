import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/router/url_strategy_native.dart'
    if (dart.library.js_interop) 'core/router/url_strategy_web.dart';
import 'app.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  configureUrlStrategy();
  runApp(const ProviderScope(child: InsoApp()));
}
