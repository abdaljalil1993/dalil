import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_envelope.dart';
import '../models/favorite_dto.dart';

class FavoriteRemoteDataSource {
  final ApiClient _api;

  FavoriteRemoteDataSource(this._api);

  /// `GET /favorites` — one page of the member's saved businesses.
  Future<Paged<FavoriteDto>> listFavorites({
    int page = 1,
    int limit = 50,
  }) async {
    final result = await _api.getPaged<FavoriteDto>(
      ApiEndpoints.favorites,
      query: {'page': page, 'limit': limit},
      parse: (raw) => FavoriteDto.fromJson(raw as Map<String, dynamic>),
    );

    return result.when(
      success: (paged) => paged,
      onFailure: (failure) => throw failure, // keep the typed Failure
    );
  }

  /// `POST /favorites/{businessId}` — toggle; the envelope's `data` is
  /// `{ isFavorite: bool }`, the final state after the flip.
  Future<bool> toggleFavorite(String businessId) async {
    final result = await _api.post<Map<String, dynamic>>(
      ApiEndpoints.favoriteToggle(businessId),
    );

    return result.when(
      success: (data) => data['isFavorite'] as bool? ?? false,
      onFailure: (failure) => throw failure, // keep the typed Failure
    );
  }
}
