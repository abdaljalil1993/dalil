import 'dart:convert';
import 'dart:typed_data';

import 'package:dalilak_mobile/core/network/interceptors/auth_interceptor.dart';
import 'package:dalilak_mobile/core/session/auth_session.dart';
import 'package:dalilak_mobile/core/storage/token_storage.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockTokenStorage extends Mock implements TokenStorage {}

/// Scripted responses — no real network, full control over status codes.
class _ScriptedAdapter implements HttpClientAdapter {
  _ScriptedAdapter(this._respond);

  final ResponseBody Function(RequestOptions options) _respond;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async =>
      _respond(options);

  @override
  void close({bool force = false}) {}
}

ResponseBody _json(Map<String, dynamic> body, {int status = 200}) =>
    ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );

void main() {
  late _MockTokenStorage storage;
  late AuthSession session;

  setUp(() {
    storage = _MockTokenStorage();
    when(() => storage.saveTokens(
            accessToken: any(named: 'accessToken'),
            refreshToken: any(named: 'refreshToken')))
        .thenAnswer((_) async {});
    when(() => storage.clear()).thenAnswer((_) async {});
    when(() => storage.readAccessToken()).thenAnswer((_) async => null);
    when(() => storage.readRefreshToken()).thenAnswer((_) async => null);
    session = AuthSession(storage);
  });

  Dio dioWith(HttpClientAdapter adapter) {
    final dio = Dio(BaseOptions(baseUrl: 'http://test.local/api/v1'));
    dio.httpClientAdapter = adapter;
    dio.interceptors.add(AuthInterceptor(
      session: session,
      dio: dio,
      refresh: () => performRefresh(dio: dio, session: session),
    ));
    return dio;
  }

  Future<DioException> get404or401(Dio dio) async {
    try {
      await dio.get<dynamic>('/favorites');
      fail('expected the original 401 to propagate');
    } on DioException catch (e) {
      return e;
    }
  }

  group('401 while the refresh fails (regression: interceptor deadlock)', () {
    setUp(() async {
      await session.setAuth(accessToken: 'expired', refreshToken: 'revoked');
    });

    test('the request completes with a 401 instead of hanging forever',
        () async {
      // Before the fix, the refresh call's own 401 enqueued behind the
      // onError callback awaiting it → circular wait → this future never
      // settled and the favorites screen showed a spinner forever.
      final dio = dioWith(_ScriptedAdapter((options) {
        if (options.path.contains('/auth/refresh')) {
          return _json({'success': false, 'message': 'Token revoked'},
              status: 401);
        }
        return _json({'success': false, 'message': 'Token expired'},
            status: 401);
      }));

      // A hang fails the test in 5s (the queue deadlock never resolves).
      final error = await get404or401(dio)
          .timeout(const Duration(seconds: 5), onTimeout: () => throw 'HUNG');

      expect(error.response?.statusCode, 401);
    });

    test('the dead session is cleared so the UI can bounce to sign-in',
        () async {
      final dio = dioWith(_ScriptedAdapter((options) {
        if (options.path.contains('/auth/refresh')) {
          return _json({'success': false}, status: 401);
        }
        return _json({'success': false}, status: 401);
      }));

      await get404or401(dio).timeout(const Duration(seconds: 5));

      expect(session.isAuthenticated, isFalse);
      expect(session.refreshToken, isNull);
      verify(() => storage.clear()).called(1);
    });

    test('the error queue stays usable for the next request', () async {
      var favoriteCalls = 0;
      final dio = dioWith(_ScriptedAdapter((options) {
        if (options.path.contains('/auth/refresh')) {
          return _json({'success': false}, status: 401);
        }
        favoriteCalls++;
        // First request 401s (deadlock in the old code); the next one must
        // still flow through the queue and resolve.
        return favoriteCalls == 1
            ? _json({'success': false}, status: 401)
            : _json({'success': true, 'data': []});
      }));

      await get404or401(dio).timeout(const Duration(seconds: 5));

      final res =
          await dio.get<dynamic>('/favorites').timeout(const Duration(seconds: 5));

      expect(res.statusCode, 200);
      expect(favoriteCalls, 2);
    });
  });

  group('401 while the refresh succeeds', () {
    test('retries once with the fresh token and resolves', () async {
      await session.setAuth(accessToken: 'expired', refreshToken: 'r1');

      String? retriedWith;
      var favoriteCalls = 0;
      final dio = dioWith(_ScriptedAdapter((options) {
        if (options.path.contains('/auth/refresh')) {
          return _json({
            'success': true,
            'data': {'accessToken': 'fresh', 'refreshToken': 'r2'},
          });
        }
        favoriteCalls++;
        if (favoriteCalls == 1) {
          return _json({'success': false, 'message': 'Token expired'},
              status: 401);
        }
        retriedWith = options.headers['Authorization']?.toString();
        return _json({'success': true, 'data': []});
      }));

      final res = await dio.get<dynamic>('/favorites')
          .timeout(const Duration(seconds: 5));

      expect(res.statusCode, 200);
      expect(retriedWith, 'Bearer fresh');
      expect(favoriteCalls, 2);
      // Rotation: the new refresh token replaced the old one.
      expect(session.refreshToken, 'r2');
      verify(() => storage.saveTokens(
            accessToken: 'fresh',
            refreshToken: 'r2',
          )).called(1);
    });
  });

  group('performRefresh', () {
    test('no refresh token → returns null without any HTTP call', () async {
      await session.setAuth(accessToken: 'expired');

      final token = await performRefresh(dio: Dio(), session: session);

      expect(token, isNull);
      expect(session.isAuthenticated, isFalse);
    });
  });
}
