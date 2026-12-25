import 'package:web/web.dart' as web;

String? readPreference(String key) {
  try {
    return web.window.localStorage.getItem(key);
  } catch (_) {
    return null;
  }
}

void writePreference(String key, String value) {
  try {
    web.window.localStorage.setItem(key, value);
  } catch (_) {
    /* Storage can be disabled. */
  }
}
