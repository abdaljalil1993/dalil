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

/// `businessId → isFavorite` — the single source of truth every heart
/// on screen paints from.
///
/// The home sections overlap (✨مميّز / ⭐الأعلى تقييماً / 🆕الأحدث can
/// hold the same business), so per-widget state would desync: one tap
/// here must repaint every card of that business at once — this map is
/// that shared state. Before the first touch a card falls back to its
/// fetched `initial`.
///
/// Hearts are per-account: crossing the sign-in boundary clears the
/// overlay so no stale heart survives a logout (or leaks into the next
/// account).
final favoriteStatesProvider = StateProvider<Map<String, bool>>((ref) {
  // A ChangeNotifier notifies with the SAME instance as previous and
  // next — comparing them never sees the sign-in change. Sample the
  // state at creation and diff it inside the listener instead.
  var wasAuthenticated = ref.read(authSessionProvider).isAuthenticated;
  ref.listen(authSessionProvider, (_, __) {
    final isAuthenticated = ref.read(authSessionProvider).isAuthenticated;
    if (isAuthenticated != wasAuthenticated) {
      wasAuthenticated = isAuthenticated;
      // `controller` is the StateProviderRef's mutation handle (the ref
      // itself has no `state` accessor until after creation).
      ref.controller.state = const {};
    }
  });
  return const {};
});
