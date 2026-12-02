import '../../../../core/error/failures.dart';
import '../../../../core/error/result.dart';
import '../../../businesses/data/mappers/business_mappers.dart';
import '../../../businesses/domain/entities/business.dart';
import '../../../businesses/domain/entities/paged_result.dart';
import '../datasources/favorite_remote_data_source.dart';
import '../../domain/repositories/favorite_repository.dart';

class FavoriteRepositoryImpl implements FavoriteRepository {
  final FavoriteRemoteDataSource _remoteDataSource;

  FavoriteRepositoryImpl(this._remoteDataSource);

  @override
  Future<Result<PagedResult<Business>>> listFavorites({
    int page = 1,
    int limit = 50,
  }) async {
    try {
      final paged = await _remoteDataSource.listFavorites(
        page: page,
        limit: limit,
      );
      // A row without its business payload is a server anomaly — skip it
      // rather than crash the whole list on one bad row.
      final items = <Business>[
        for (final row in paged.items)
          if (row.business != null) row.business!.toEntity(),
      ];
      return Success(PagedResult(
        items: items,
        total: paged.total,
        hasNext: paged.hasNext,
      ));
    } on Failure catch (f) {
      return FailureResult(f);
    } catch (e) {
      return FailureResult(Failure(message: e.toString()));
    }
  }

  @override
  Future<Result<bool>> toggleFavorite(String businessId) async {
    try {
      return Success(await _remoteDataSource.toggleFavorite(businessId));
    } on Failure catch (f) {
      return FailureResult(f);
    } catch (e) {
      return FailureResult(Failure(message: e.toString()));
    }
  }
}
