import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inso_app/features/auth/auth.dart';

const _token = 'abcdefghijklmnopqrstuvwxyz0123456789_-ABCDE';

void main() {
  test('extracts only valid email-link fragment tokens', () {
    expect(authLinkToken('token=$_token'), _token);
    expect(authLinkToken(_token), _token);
    expect(authLinkToken('token=%61${_token.substring(1)}'), _token);
    expect(authLinkToken('token=short'), isNull);
    expect(authLinkToken('token=%GG'), isNull);
    expect(authLinkToken(''), isNull);
  });

  for (final web in [true, false]) {
    test(
      '${web ? 'Web' : 'Native'} restores, signs in, and signs out',
      () async {
        final server = _AuthServer(web: web);
        final container = server.container();
        addTearDown(container.dispose);
        expect(await container.read(authProvider.future), isNull);
        final auth = container.read(authProvider.notifier);
        await auth.login(
          email: ' student@example.com ',
          password: 'LongPassword1',
        );
        expect(
          container.read(authProvider).requireValue?.user.email,
          'student@example.com',
        );
        expect(server.tokenSaved, web ? 0 : 1);
        container.invalidate(authProvider);
        expect((await container.read(authProvider.future))?.role, 'STUDENT');
        await auth.logout();
        expect(container.read(authProvider).requireValue, isNull);
        expect(server.serverSession, false);
        expect(server.localToken, isNull);
        expect(server.tokenCleared, web ? 0 : 2);
      },
    );
  }

  test('forced password change revokes all local access on success', () async {
    final server = _AuthServer(web: false)..mustChange = true;
    final container = server.container();
    addTearDown(container.dispose);
    final auth = container.read(authProvider.notifier);
    await auth.login(email: 'student@example.com', password: 'LongPassword1');
    final session = container.read(authProvider).requireValue;
    expect(session?.mustChangePassword, isTrue);
    expect(session?.role, 'SUPER_ADMIN');
    await auth.changePassword(
      currentPassword: 'LongPassword1',
      password: 'OtherPassword1',
    );
    expect(container.read(authProvider).requireValue, isNull);
    expect(server.localToken, isNull);
    expect(server.mustChange, isFalse);
  });

  test(
    'register, recover, verify, and reset use their actual API endpoints',
    () async {
      final server = _AuthServer(web: true);
      final container = server.container();
      addTearDown(container.dispose);
      final auth = container.read(authProvider.notifier);
      await container.read(authProvider.future);
      await auth.register(
        name: ' Student ',
        email: ' student@example.com ',
        password: 'LongPassword1',
        locale: 'ar',
      );
      await auth.forgotPassword(' student@example.com ');
      await auth.verifyEmail(_token);
      await auth.login(email: 'student@example.com', password: 'LongPassword1');
      await auth.resetPassword(token: _token, password: 'OtherPassword1');
      expect(server.requests['register'], {
        'name': 'Student',
        'email': 'student@example.com',
        'password': 'LongPassword1',
        'locale': 'ar',
        'transport': 'cookie',
      });
      expect(server.requests['forgot-password'], {
        'email': 'student@example.com',
      });
      expect(server.requests['verify-email'], {'token': _token});
      expect(server.requests['reset-password'], {
        'token': _token,
        'password': 'OtherPassword1',
      });
      expect(await container.read(authProvider.future), isNull);
    },
  );

  test(
    'rate limit failures preserve Retry-After without treating login as authenticated',
    () async {
      final server = _AuthServer(web: true)..rateLimited = true;
      final container = server.container();
      addTearDown(container.dispose);
      final auth = container.read(authProvider.notifier);
      await expectLater(
        auth.login(email: 'student@example.com', password: 'LongPassword1'),
        throwsA(
          isA<AuthFailure>()
              .having((e) => e.code, 'code', 'RATE_LIMITED')
              .having(
                (e) => e.retryAfter,
                'retryAfter',
                const Duration(seconds: 17),
              ),
        ),
      );
      expect(container.read(authProvider).requireValue, isNull);
    },
  );

  testWidgets(
    'missing reset fragment hides the password form without an API call',
    (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(home: ResetPasswordPage(token: '')),
        ),
      );
      expect(
        find.text('This link is invalid or has expired. Request a new one.'),
        findsOneWidget,
      );
      expect(find.byType(EditableText), findsNothing);
    },
  );

  testWidgets('verification submits the token from the URI fragment', (
    tester,
  ) async {
    final server = _AuthServer(web: true);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [authApiProvider.overrideWithValue(server.api)],
        child: const MaterialApp(home: VerifyEmailPage(token: 'token=$_token')),
      ),
    );
    expect(server.requests, isEmpty);
    await tester.tap(find.widgetWithText(FilledButton, 'Verify your email'));
    await tester.pumpAndSettle();
    expect(server.requests['verify-email'], {'token': _token});
    expect(find.text('Your email is verified. You can sign in now.'), findsOneWidget);
  });

  testWidgets('temporary-password users cannot see protected content', (
    tester,
  ) async {
    final server = _AuthServer(web: true)
      ..serverSession = true
      ..mustChange = true;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [authApiProvider.overrideWithValue(server.api)],
        child: const MaterialApp(home: WorkspacePage(admin: true)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Administration'), findsNothing);
    expect(find.text('Change your password'), findsOneWidget);
  });

  testWidgets('workspace does not show signed-in content without a session', (
    tester,
  ) async {
    final server = _AuthServer(web: true);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [authApiProvider.overrideWithValue(server.api)],
        child: const MaterialApp(home: WorkspacePage()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Your workspace'), findsNothing);
    expect(find.text('Sign in'), findsOneWidget);
  });
}

class _AuthServer {
  _AuthServer({required this.web}) {
    dio.interceptors.add(InterceptorsWrapper(onRequest: _request));
  }

  final bool web;
  final dio = Dio(BaseOptions(baseUrl: 'https://example.invalid'));
  final requests = <String, Object?>{};
  bool serverSession = false;
  bool mustChange = false;
  bool rateLimited = false;
  String? localToken;
  int tokenSaved = 0;
  int tokenCleared = 0;

  late final api = AuthApi(
    dio,
    web: web,
    saveToken: (value) async {
      tokenSaved++;
      localToken = value;
    },
    clearToken: () async {
      tokenCleared++;
      localToken = null;
    },
  );

  ProviderContainer container() =>
      ProviderContainer(overrides: [authApiProvider.overrideWithValue(api)]);

  void _request(RequestOptions request, RequestInterceptorHandler handler) {
    final path = request.path;
    expect(path, startsWith('/api/auth/'));
    final endpoint = path.split('/').last;
    requests[endpoint] = request.data;
    void success(int status, [Object? data]) => handler.resolve(
      Response<Object?>(
        requestOptions: request,
        statusCode: status,
        data: data,
      ),
    );
    void failure(
      int status,
      String code, [
      Map<String, List<String>> headers = const {},
    ]) => handler.reject(
      DioException.badResponse(
        statusCode: status,
        requestOptions: request,
        response: Response(
          requestOptions: request,
          statusCode: status,
          data: {'code': code},
          headers: Headers.fromMap(headers),
        ),
      ),
    );
    switch (endpoint) {
      case 'me':
        expect(request.method, 'GET');
        if (!serverSession || (!web && localToken == null)) {
          failure(401, 'UNAUTHENTICATED');
        } else {
          success(200, {
            'id': 'test-user',
            'name': 'Student',
            'email': 'student@example.com',
            'role': mustChange ? 'SUPER_ADMIN' : 'STUDENT',
            'mustChangePassword': mustChange,
          });
        }
      case 'login':
        expect(request.method, 'POST');
        expect(request.data, {
          'email': 'student@example.com',
          'password': 'LongPassword1',
          'transport': web ? 'cookie' : 'bearer',
        });
        if (rateLimited) {
          failure(429, 'RATE_LIMITED', {
            'retry-after': ['17'],
          });
        } else {
          serverSession = true;
          success(200, web ? {'authenticated': true} : {'token': _token});
        }
      case 'logout':
        expect(request.method, 'POST');
        expect(serverSession, isTrue);
        if (!web) expect(localToken, _token);
        serverSession = false;
        success(204);
      case 'change-password':
        expect(request.method, 'POST');
        expect(request.data, {
          'currentPassword': 'LongPassword1',
          'password': 'OtherPassword1',
        });
        expect(mustChange, isTrue);
        expect(localToken, _token);
        serverSession = false;
        mustChange = false;
        success(204);
      case 'register' || 'forgot-password':
        expect(request.method, 'POST');
        success(202, {'accepted': true});
      case 'verify-email' || 'reset-password':
        expect(request.method, 'POST');
        if (endpoint == 'reset-password') serverSession = false;
        success(204);
      default:
        fail('Unexpected endpoint: $endpoint');
    }
  }
}
