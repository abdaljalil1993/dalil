import 'package:dalilak_mobile/core/di/providers.dart';
import 'package:dalilak_mobile/core/error/failures.dart';
import 'package:dalilak_mobile/core/network/api_envelope.dart';
import 'package:dalilak_mobile/core/storage/local_storage.dart';
import 'package:dalilak_mobile/features/businesses/businesses.dart';
import 'package:dalilak_mobile/features/businesses/data/datasources/business_remote_data_source.dart';
import 'package:dalilak_mobile/features/businesses/data/models/business_dto.dart';
import 'package:dalilak_mobile/features/businesses/data/repositories/business_repository_impl.dart';
import 'package:dalilak_mobile/features/businesses/domain/entities/paged_result.dart';
import 'package:dalilak_mobile/features/catalog/domain/entities/category.dart';
import 'package:dalilak_mobile/features/catalog/domain/entities/city.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockBusinessDataSource extends Mock implements BusinessRemoteDataSource {}

Business _business({String name = 'عيادة النور'}) => Business(
      id: '1',
      slug: 'clinic-al-nour',
      name: name,
      category: Category(
        id: 1,
        slug: 'doctors',
        name: 'أطباء',
        displayOrder: 0,
        businessCount: 0,
      ),
      city: City(
        id: '6',
        slug: 'latakia',
        name: 'اللاذقية',
        businessCount: 0,
      ),
      averageRating: 4.5,
      reviewCount: 3,
      isFeatured: false,
      isVerified: false,
      isActive: true,
      status: 'approved',
      createdAt: DateTime(2026),
    );

/// Args of page 1 for [kind] — the exact record the screen watches.
BrowseQuery _page1(BusinessListKind kind) => (
      sort: kind.sort,
      featuredOnly: kind.featuredOnly,
      page: 1,
    );

void main() {
  // ───────────────────────── kind → browse contract ─────────────────────────

  group('BusinessListKind', () {
    test('each section maps onto the browse contract', () {
      expect(BusinessListKind.featured.featuredOnly, isTrue);
      expect(BusinessListKind.featured.sort, isNull); // server default
      expect(BusinessListKind.topRated.sort, 'rating');
      expect(BusinessListKind.topRated.featuredOnly, isFalse);
      expect(BusinessListKind.newest.sort, 'newest');
    });

    test('titles match the home sections they open', () {
      expect(BusinessListKind.featured.title, '✨ مميّز');
      expect(BusinessListKind.topRated.title, '⭐ الأعلى تقييماً');
      expect(BusinessListKind.newest.title, '🆕 الأحدث');
    });

    test('parse round-trips every kind and rejects junk', () {
      for (final kind in BusinessListKind.values) {
        expect(BusinessListKind.parse(kind.name), kind);
      }
      expect(BusinessListKind.parse('junk'), isNull);
      expect(BusinessListKind.parse(null), isNull);
    });
  });

  // ───────────────────────── repository ─────────────────────────

  group('BusinessRepositoryImpl.browseBusinesses', () {
    late _MockBusinessDataSource ds;

    setUp(() => ds = _MockBusinessDataSource());

    const businessJson = <String, dynamic>{
      'id': 42,
      'slug': 'clinic-al-nour',
      'name': 'عيادة النور',
      'category': {
        'id': 1,
        'slug': 'doctors',
        'name': 'أطباء',
        'displayOrder': 0,
      },
      'city': {'id': 6, 'slug': 'latakia', 'name': 'اللاذقية'},
    };

    test('maps rows to entities and keeps the pagination meta', () async {
      when(() => ds.browseBusinesses(
            sort: 'newest',
            featuredOnly: false,
            page: 2,
            limit: 50,
          )).thenAnswer(
        (_) async => Paged(
          items: [BusinessDto.fromJson(businessJson)],
          meta: ApiMeta(
            total: 12,
            page: 2,
            limit: 50,
            totalPages: 1,
            hasNext: false,
          ),
        ),
      );

      final result =
          await BusinessRepositoryImpl(ds).browseBusinesses(sort: 'newest', page: 2);

      expect(result.isSuccess, isTrue);
      final paged = result.dataOrNull!;
      expect(paged.items.single.name, 'عيادة النور');
      expect(paged.total, 12);
      expect(paged.hasNext, isFalse);
      verify(() => ds.browseBusinesses(
            sort: 'newest',
            featuredOnly: false,
            page: 2,
            limit: 50,
          )).called(1);
    });

    test('featuredOnly is forwarded to the data source', () async {
      when(() => ds.browseBusinesses(
            sort: null,
            featuredOnly: true,
            page: 1,
            limit: 50,
          )).thenAnswer(
        (_) async => Paged(items: const [], meta: ApiMeta(total: 0)),
      );

      final result =
          await BusinessRepositoryImpl(ds).browseBusinesses(featuredOnly: true);

      expect(result.isSuccess, isTrue);
      expect(result.dataOrNull!.items, isEmpty);
      verify(() => ds.browseBusinesses(
            sort: null,
            featuredOnly: true,
            page: 1,
            limit: 50,
          )).called(1);
    });

    test('a data-source Failure passes through untouched', () async {
      when(() => ds.browseBusinesses(
            sort: null,
            featuredOnly: false,
            page: 1,
            limit: 50,
          )).thenThrow(const Failure(message: 'الشبكة متوقفة'));

      final result = await BusinessRepositoryImpl(ds).browseBusinesses();

      expect(result.isFailure, isTrue);
      expect(result.failureOrNull?.message, 'الشبكة متوقفة');
    });
  });

  // ───────────────────────── screen states ─────────────────────────

  group('BusinessListScreen', () {
    late LocalStorage storage;

    setUp(() async {
      // BusinessCard reads localStorageProvider (set in main() normally).
      SharedPreferences.setMockInitialValues({});
      storage = await LocalStorage.load();
    });

    Widget harness(List<Override> overrides, BusinessListKind kind) =>
        ProviderScope(
          overrides: [
            localStorageProvider.overrideWithValue(storage),
            ...overrides,
          ],
          child: MaterialApp(
            home: BusinessListScreen(kind: kind),
          ),
        );

    testWidgets('shows the section title and its businesses',
        (tester) async {
      const kind = BusinessListKind.newest;
      await tester.pumpWidget(harness([
        browseBusinessesProvider(_page1(kind)).overrideWith(
          (ref) async => PagedResult(items: [_business()], total: 1),
        ),
      ], kind));
      await tester.pumpAndSettle();

      expect(find.text(kind.title), findsOneWidget); // app bar
      expect(find.text('عيادة النور'), findsOneWidget); // the card
    });

    testWidgets('empty list explains itself instead of spinning',
        (tester) async {
      const kind = BusinessListKind.featured;
      await tester.pumpWidget(harness([
        browseBusinessesProvider(_page1(kind)).overrideWith(
          (ref) async => PagedResult(items: const [], total: 0),
        ),
      ], kind));
      await tester.pumpAndSettle();

      expect(find.text('لا توجد نشاطات في هذه القائمة بعد'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });

    testWidgets('a failed page offers a retry', (tester) async {
      const kind = BusinessListKind.topRated;
      await tester.pumpWidget(harness([
        browseBusinessesProvider(_page1(kind)).overrideWith((ref) async {
          throw Failure(message: 'تعذّر تحميل القائمة');
        }),
      ], kind));
      await tester.pumpAndSettle();

      expect(find.text('تعذّر تحميل القائمة'), findsOneWidget);
    });
  });
}
