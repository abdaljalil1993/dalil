import 'dart:async';

import 'package:dalilak_mobile/core/di/providers.dart';
import 'package:dalilak_mobile/core/error/failures.dart';
import 'package:dalilak_mobile/core/error/result.dart';
import 'package:dalilak_mobile/core/network/api_envelope.dart';
import 'package:dalilak_mobile/core/session/auth_session.dart';
import 'package:dalilak_mobile/core/storage/token_storage.dart';
import 'package:dalilak_mobile/features/businesses/data/models/business_dto.dart';
import 'package:dalilak_mobile/features/businesses/domain/entities/business.dart';
import 'package:dalilak_mobile/features/businesses/domain/entities/paged_result.dart';
import 'package:dalilak_mobile/features/favorites/data/datasources/favorite_remote_data_source.dart';
import 'package:dalilak_mobile/features/favorites/data/models/favorite_dto.dart';
import 'package:dalilak_mobile/features/favorites/data/repositories/favorite_repository_impl.dart';
import 'package:dalilak_mobile/features/favorites/favorites.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockFavoriteDataSource extends Mock
    implements FavoriteRemoteDataSource {}

class _MockTokenStorage extends Mock implements TokenStorage {}

/// Toggle-only fake: the widget tests care about UI state, not IO.
class _FakeFavoriteRepository implements FavoriteRepository {
  _FakeFavoriteRepository({this.fail = false});

  bool fail;

  /// When set, [toggleFavorite] waits here — lets a test observe the
  /// optimistic frame before the server's answer lands (`tester.tap`
  /// flushes microtasks, so without a gate the answer arrives first).
  Completer<void>? gate;

  @override
  Future<Result<bool>> toggleFavorite(String businessId) async {
    final pending = gate;
    if (pending != null) await pending.future;
    return fail
        ? FailureResult(const Failure(message: 'تعذّر حفظ القلب'))
        : Success(true);
  }

  @override
  Future<Result<PagedResult<Business>>> listFavorites({
    int page = 1,
    int limit = 50,
  }) async =>
      Success(PagedResult(items: const <Business>[], total: 0, hasNext: false));
}

void main() {
  late _MockFavoriteDataSource ds;

  setUp(() => ds = _MockFavoriteDataSource());

  /// The exact payload shape `serializeBusiness` emits inside a
  /// favorites row (and on its own in browse/details).
  const businessJson = <String, dynamic>{
    'id': 42,
    'slug': 'clinic-al-nour',
    'name': 'عيادة النور',
    'isFavorite': true,
    'category': {'id': 1, 'slug': 'doctors', 'name': 'أطباء', 'displayOrder': 0},
    'city': {'id': 6, 'slug': 'latakia', 'name': 'اللاذقية'},
  };

  Map<String, dynamic> detailsJson() {
    final json = Map<String, dynamic>.from(businessJson)
      ..remove('isFavorite')
      ..['viewer'] = {'isFavorite': true, 'canManage': false, 'myReview': null};
    return json;
  }

  group('BusinessDto.isFavorite', () {
    test('reads the top-level flag that browse lists send', () {
      expect(BusinessDto.fromJson(businessJson).isFavorite, isTrue);
    });

    test('reads the nested viewer flag the details endpoint sends', () {
      expect(BusinessDto.fromJson(detailsJson()).isFavorite, isTrue);
    });

    test('absent everywhere → false (guest sees an empty heart)', () {
      final json = Map<String, dynamic>.from(businessJson)
        ..remove('isFavorite');
      expect(BusinessDto.fromJson(json).isFavorite, isFalse);
    });
  });

  group('FavoriteDto', () {
    test('unwraps the row into its business payload', () {
      final row = FavoriteDto.fromJson({
        'id': 7,
        'createdAt': '2026-12-02T10:00:00.000Z',
        'business': businessJson,
      });

      expect(row.id, '7');
      expect(row.business, isNotNull);
      expect(row.business!.name, 'عيادة النور');
      expect(row.business!.isFavorite, isTrue);
    });
  });

  group('FavoriteRepositoryImpl.toggleFavorite', () {
    test("returns the server's final state", () async {
      when(() => ds.toggleFavorite('b1')).thenAnswer((_) async => true);

      final result = await FavoriteRepositoryImpl(ds).toggleFavorite('b1');

      expect(result.isSuccess, isTrue);
      expect(result.dataOrNull, isTrue);
      verify(() => ds.toggleFavorite('b1')).called(1);
    });

    test('keeps the typed Failure (401) instead of throwing', () async {
      when(() => ds.toggleFavorite('b1')).thenThrow(
        const Failure(message: 'سجّل دخولك أولاً', status: 401),
      );

      final result = await FavoriteRepositoryImpl(ds).toggleFavorite('b1');

      expect(result.isFailure, isTrue);
      expect(result.failureOrNull?.status, 401);
      expect(result.failureOrNull?.message, 'سجّل دخولك أولاً');
    });
  });

  group('FavoriteRepositoryImpl.listFavorites', () {
    Paged<FavoriteDto> page(List<FavoriteDto> rows, {int total = 1}) => Paged(
          items: rows,
          meta: ApiMeta(
            total: total,
            page: 1,
            limit: 50,
            totalPages: 1,
            hasNext: false,
          ),
        );

    test('maps rows to entities and keeps the pagination meta', () async {
      when(() => ds.listFavorites(page: 1, limit: 50)).thenAnswer(
        (_) async => page(
          [FavoriteDto.fromJson({'id': 1, 'business': businessJson})],
          total: 12,
        ),
      );

      final result = await FavoriteRepositoryImpl(ds).listFavorites();

      expect(result.isSuccess, isTrue);
      final paged = result.dataOrNull!;
      expect(paged.items.single.name, 'عيادة النور');
      expect(paged.items.single.isFavorite, isTrue);
      expect(paged.total, 12);
      expect(paged.hasNext, isFalse);
    });

    test('a row without its business payload is skipped, not fatal',
        () async {
      when(() => ds.listFavorites(page: 1, limit: 50))
          .thenAnswer((_) async => page([const FavoriteDto(id: '9')]));

      final result = await FavoriteRepositoryImpl(ds).listFavorites();

      expect(result.isSuccess, isTrue);
      expect(result.dataOrNull!.items, isEmpty);
    });

    test('a data-source Failure passes through untouched', () async {
      when(() => ds.listFavorites(page: 1, limit: 50)).thenThrow(
        const Failure(message: 'الشبكة متوقفة'),
      );

      final result = await FavoriteRepositoryImpl(ds).listFavorites();

      expect(result.isFailure, isTrue);
      expect(result.failureOrNull?.message, 'الشبكة متوقفة');
    });
  });

  // ───────────────── shared heart state (cross-section sync) ─────────────────

  group('FavoriteButton shared state', () {
    late _MockTokenStorage storage;
    late AuthSession session;
    late _FakeFavoriteRepository repo;

    Future<void> pumpHearts(WidgetTester tester) async {
      await tester.pumpWidget(ProviderScope(
        overrides: [
          favoriteRepositoryProvider.overrideWithValue(repo),
          authSessionProvider.overrideWith((ref) => session),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: Row(
              children: [
                FavoriteButton(businessId: 'b1'),
                FavoriteButton(businessId: 'b1'),
              ],
            ),
          ),
        ),
      ));
    }

    setUp(() async {
      storage = _MockTokenStorage();
      when(() => storage.saveTokens(
            accessToken: any(named: 'accessToken'),
            refreshToken: any(named: 'refreshToken'),
          )).thenAnswer((_) async {});
      when(() => storage.clear()).thenAnswer((_) async {});
      session = AuthSession(storage);
      await session.setAuth(accessToken: 'a', refreshToken: 'r');
      repo = _FakeFavoriteRepository();
    });

    testWidgets('one tap repaints every card of the same business',
        (tester) async {
      repo = _FakeFavoriteRepository()..gate = Completer<void>();
      await pumpHearts(tester);
      expect(find.byIcon(Icons.favorite_border_rounded), findsNWidgets(2));

      // The home sections overlap: the same business sits in ✨مميّز AND
      // 🆕الأحدث — one tap must light BOTH copies at once.
      await tester.tap(find.byType(IconButton).first);
      await tester.pump();

      // In flight: optimistic, before the server has answered.
      expect(find.byIcon(Icons.favorite_rounded), findsNWidgets(2));

      repo.gate!.complete(); // the server confirms
      await tester.pump();
      expect(find.byIcon(Icons.favorite_rounded), findsNWidgets(2)); // no flicker
    });

    testWidgets('a failed toggle rolls every copy back and explains why',
        (tester) async {
      repo = _FakeFavoriteRepository(fail: true)..gate = Completer<void>();
      await pumpHearts(tester);

      await tester.tap(find.byType(IconButton).first);
      await tester.pump();
      expect(find.byIcon(Icons.favorite_rounded), findsNWidgets(2)); // optimistic

      repo.gate!.complete(); // the server refuses
      await tester.pump(); // rollback everywhere
      await tester.pump(const Duration(milliseconds: 300)); // snackbar enters

      expect(find.byIcon(Icons.favorite_border_rounded), findsNWidgets(2));
      expect(find.text('تعذّر حفظ القلب'), findsOneWidget);
    });

    testWidgets('signing out clears every shared heart', (tester) async {
      await pumpHearts(tester);
      await tester.tap(find.byType(IconButton).first);
      await tester.pump();
      expect(find.byIcon(Icons.favorite_rounded), findsNWidgets(2));

      await session.clear(); // per-account overlay must not leak out
      await tester.pump();

      expect(find.byIcon(Icons.favorite_border_rounded), findsNWidgets(2));
    });
  });
}
