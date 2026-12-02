import 'package:dalilak_mobile/core/error/failures.dart';
import 'package:dalilak_mobile/core/network/api_envelope.dart';
import 'package:dalilak_mobile/features/businesses/data/models/business_dto.dart';
import 'package:dalilak_mobile/features/favorites/data/datasources/favorite_remote_data_source.dart';
import 'package:dalilak_mobile/features/favorites/data/models/favorite_dto.dart';
import 'package:dalilak_mobile/features/favorites/data/repositories/favorite_repository_impl.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockFavoriteDataSource extends Mock
    implements FavoriteRemoteDataSource {}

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
}
