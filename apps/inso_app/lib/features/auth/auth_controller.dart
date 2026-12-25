import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_client.dart';

final authProvider = AsyncNotifierProvider<AuthController, AuthSession?>(
  AuthController.new,
);
final authControllerProvider = authProvider;

final authApiProvider = Provider<AuthApi>((ref) {
  return AuthApi(
    ref.watch(apiProvider),
    web: kIsWeb,
    saveToken: (token) => sessionStorage.write(key: sessionKey, value: token),
    clearToken: () => sessionStorage.delete(key: sessionKey),
  );
});

class AuthController extends AsyncNotifier<AuthSession?> {
  bool _changingSession = false;

  AuthApi get _api => ref.read(authApiProvider);

  @override
  Future<AuthSession?> build() => ref.watch(authApiProvider).restore();

  Future<void> login({required String email, required String password}) =>
      _changeSession((api) => api.login(email: email, password: password));

  Future<void> logout() => _changeSession((api) async {
    await api.logout();
    return null;
  });

  Future<void> changePassword({
    required String currentPassword,
    required String password,
  }) => _changeSession((api) async {
    try {
      await api.changePassword(
        currentPassword: currentPassword,
        password: password,
      );
    } on AuthFailure catch (failure) {
      if (failure.code != 'UNAUTHENTICATED') rethrow;
      return api.restore();
    }
    return null;
  });

  Future<void> _changeSession(
    Future<AuthSession?> Function(AuthApi) operation,
  ) async {
    if (_changingSession) throw const AuthFailure('AUTH_BUSY');
    _changingSession = true;
    try {
      // Do not let initial restoration overwrite a newer login or logout.
      try {
        await future;
      } catch (_) {
        // A failed startup probe should not prevent a fresh login.
      }
      final session = await operation(_api);
      state = AsyncData(session);
    } on _SessionRevoked catch (failure) {
      // The server already revoked access. Fail closed even if native storage
      // cleanup failed, and discard the stale bearer on the next restore.
      state = const AsyncData(null);
      throw failure.cause;
    } finally {
      _changingSession = false;
    }
  }

  Future<void> register({
    required String name,
    required String email,
    required String password,
    required String locale,
  }) => _api.register(
    name: name,
    email: email,
    password: password,
    locale: locale,
  );

  Future<void> forgotPassword(String email) => _api.forgotPassword(email);
  Future<void> verifyEmail(String token) => _api.verifyEmail(token);
  Future<void> resetPassword({
    required String token,
    required String password,
  }) async {
    await _api.resetPassword(token: token, password: password);
    // Reset revokes sessions for that account. Recheck a session rather than
    // assuming the link belonged to the currently signed-in account.
    if (!_changingSession && (state.isLoading || state.asData?.value != null)) {
      ref.invalidateSelf();
    }
  }
}

class AuthSession {
  const AuthSession({required this.user, required this.mustChangePassword});

  final AuthUser user;
  final bool mustChangePassword;
  String get role => user.role;

  factory AuthSession.fromJson(Map<String, dynamic> json) {
    if (json case {
      'id': final String id,
      'name': final String name,
      'email': final String email,
      'role': final String role,
      'mustChangePassword': final bool mustChangePassword,
    }) {
      return AuthSession(
        user: AuthUser(id: id, name: name, email: email, role: role),
        mustChangePassword: mustChangePassword,
      );
    }
    throw const AuthFailure('INVALID_RESPONSE');
  }
}

class AuthUser {
  const AuthUser({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
  });
  final String id;
  final String name;
  final String email;
  final String role;
}

class AuthFailure implements Exception {
  const AuthFailure(this.code, {this.retryAfter});
  final String code;
  final Duration? retryAfter;
}

class _SessionRevoked implements Exception {
  const _SessionRevoked(this.cause);
  final AuthFailure cause;
}

/// The browser relies on an HttpOnly cookie; only native uses secure storage.
class AuthApi {
  AuthApi(
    this._dio, {
    required bool web,
    required Future<void> Function(String) saveToken,
    required Future<void> Function() clearToken,
  }) : _web = web,
       _saveToken = saveToken,
       _clearToken = clearToken;

  static const _prefix = '/api/auth';
  final Dio _dio;
  final bool _web;
  final Future<void> Function(String) _saveToken;
  final Future<void> Function() _clearToken;

  Future<AuthSession?> restore() async {
    try {
      return await _me();
    } on DioException catch (error) {
      if (error.response?.statusCode != 401) throw _failure(error);
      if (!_web) await _storage(_clearToken);
      return null;
    }
  }

  Future<AuthSession> login({
    required String email,
    required String password,
  }) => _request(() async {
    final response = await _dio.post<Map<String, dynamic>>(
      '$_prefix/login',
      data: {
        'email': email.trim(),
        'password': password,
        'transport': _web ? 'cookie' : 'bearer',
      },
    );
    if (!_web) {
      final token = response.data?['token'];
      if (token is! String || token.isEmpty) {
        throw const AuthFailure('INVALID_RESPONSE');
      }
      await _storage(() => _saveToken(token));
    }
    final session = await restore();
    if (session == null) throw const AuthFailure('SESSION_UNAVAILABLE');
    return session;
  });

  Future<AuthSession> _me() async {
    final response = await _dio.get<Map<String, dynamic>>('$_prefix/me');
    return AuthSession.fromJson(response.data ?? {});
  }

  Future<void> logout() async {
    await _post('logout');
    await _clearAfterRevocation();
  }

  Future<void> changePassword({
    required String currentPassword,
    required String password,
  }) async {
    await _post('change-password', {
      'currentPassword': currentPassword,
      'password': password,
    });
    await _clearAfterRevocation();
  }

  Future<void> _clearAfterRevocation() async {
    if (_web) return;
    try {
      await _storage(_clearToken);
    } on AuthFailure catch (failure) {
      throw _SessionRevoked(failure);
    }
  }

  Future<void> register({
    required String name,
    required String email,
    required String password,
    required String locale,
  }) => _post('register', {
    'name': name.trim(),
    'email': email.trim(),
    'password': password,
    'locale': locale,
    'transport': _web ? 'cookie' : 'bearer',
  });

  Future<void> forgotPassword(String email) =>
      _post('forgot-password', {'email': email.trim()});

  Future<void> verifyEmail(String token) =>
      _post('verify-email', {'token': token});

  Future<void> resetPassword({
    required String token,
    required String password,
  }) => _post('reset-password', {'token': token, 'password': password});

  Future<void> _post(String path, [Map<String, String>? data]) =>
      _request(() async => _dio.post<void>('$_prefix/$path', data: data));

  Future<T> _request<T>(Future<T> Function() operation) async {
    try {
      return await operation();
    } on DioException catch (error) {
      throw _failure(error);
    }
  }

  Future<void> _storage(Future<void> Function() operation) async {
    try {
      await operation();
    } catch (_) {
      throw const AuthFailure('SECURE_STORAGE_UNAVAILABLE');
    }
  }

  AuthFailure _failure(DioException error) {
    final response = error.response;
    if (response?.statusCode == 429) {
      final seconds = int.tryParse(
        response?.headers.value('retry-after') ?? '',
      );
      return AuthFailure(
        'RATE_LIMITED',
        retryAfter: Duration(
          seconds: seconds == null || seconds < 1 ? 60 : seconds,
        ),
      );
    }
    final body = response?.data;
    final code = body is Map ? body['code'] : null;
    return AuthFailure(
      code is String
          ? code
          : response == null
          ? 'NETWORK_ERROR'
          : 'REQUEST_FAILED',
    );
  }
}

/// Mail links use `#token=...`; do not read it from a query or persist it.
String? authLinkToken(String fragment) {
  final valid = RegExp(r'^[a-zA-Z0-9_-]{43}$');
  if (valid.hasMatch(fragment)) return fragment;
  try {
    final token = Uri.splitQueryString(fragment)['token'];
    return token != null && valid.hasMatch(token) ? token : null;
  } on FormatException {
    return null;
  } on ArgumentError {
    return null;
  }
}
