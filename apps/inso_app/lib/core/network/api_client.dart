import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../config/app_config.dart';
import 'adapter_native.dart' if (dart.library.js_interop) 'adapter_web.dart';

const sessionStorage = FlutterSecureStorage();
const sessionKey = 'inso_bearer_session';
final apiProvider = Provider<Dio>((ref) {
  final dio = Dio(
    BaseOptions(
      baseUrl: AppConfig.apiBaseUrl,
      connectTimeout: const Duration(seconds: 8),
      receiveTimeout: const Duration(seconds: 30),
    ),
  );
  configureAdapter(dio);
  if (!kIsWeb) {
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          try {
            final token = await sessionStorage.read(key: sessionKey);
            if (token != null) {
              options.headers['Authorization'] = 'Bearer $token';
            }
            handler.next(options);
          } catch (error, stack) {
            handler.reject(
              DioException(
                requestOptions: options,
                error: error,
                stackTrace: stack,
              ),
            );
          }
        },
      ),
    );
  }
  ref.onDispose(dio.close);
  return dio;
});
