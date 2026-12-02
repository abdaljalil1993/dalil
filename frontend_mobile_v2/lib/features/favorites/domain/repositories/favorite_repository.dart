import '../../../../core/error/result.dart';
import '../../../businesses/domain/entities/business.dart';
import '../../../businesses/domain/entities/paged_result.dart';

/// The signed-in member's favorites (`/favorites`).
///
/// Toggle is a non-sensitive idempotent write → repository directly
/// (decision matrix §5: UseCases are for sensitive operations only).
abstract class FavoriteRepository {
  /// One page of saved businesses (`GET /favorites`).
  Future<Result<PagedResult<Business>>> listFavorites({
    int page = 1,
    int limit = 50,
  });

  /// Add/remove a favorite (`POST /favorites/{businessId}`).
  /// Returns the server's final state — the only truth the UI paints.
  Future<Result<bool>> toggleFavorite(String businessId);
}
