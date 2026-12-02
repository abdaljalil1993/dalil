import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../businesses/domain/entities/business.dart';
import '../../businesses/domain/entities/paged_result.dart';
import '../data/datasources/favorite_remote_data_source.dart';
import '../data/repositories/favorite_repository_impl.dart';
import '../domain/repositories/favorite_repository.dart';

// ───────────────────────── data layer (DI) ─────────────────────────

final favoriteRemoteDataSourceProvider = Provider<FavoriteRemoteDataSource>(
  (ref) => FavoriteRemoteDataSource(ref.watch(apiClientProvider)),
);

final favoriteRepositoryProvider = Provider<FavoriteRepository>(
  (ref) => FavoriteRepositoryImpl(ref.watch(favoriteRemoteDataSourceProvider)),
);

// ───────────────────────── presentation ─────────────────────────

/// One page of saved businesses.
///
/// `autoDispose` → a closed favorites screen releases the payload.
/// Every toggle bumps [favoritesVersionProvider], which this provider
/// watches — so all loaded pages refetch together (event-driven, never
/// invalidated from inside a build).
final favoritesListProvider = FutureProvider.autoDispose
    .family<PagedResult<Business>, int>((ref, page) async {
  ref.watch(favoritesVersionProvider);
  final result = await ref.watch(favoriteRepositoryProvider).listFavorites(
        page: page,
      );
  return result.when(
    success: (paged) => paged,
    onFailure: (failure) => throw failure, // keeps the typed Failure
  );
});

/// Version counter bumped after every favorite toggle — the single
/// event that refreshes the list wherever it is on screen.
final favoritesVersionProvider = StateProvider<int>((ref) => 0);
