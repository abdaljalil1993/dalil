import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../businesses/domain/entities/paged_result.dart';
import '../data/datasources/notification_remote_data_source.dart';
import '../data/repositories/notification_repository_impl.dart';
import '../domain/entities/app_notification.dart';
import '../domain/repositories/notification_repository.dart';

// ───────────────────────── data layer (DI) ─────────────────────────

final notificationRemoteDataSourceProvider = Provider<NotificationRemoteDataSource>(
  (ref) => NotificationRemoteDataSource(ref.watch(apiClientProvider)),
);

final notificationRepositoryProvider = Provider<NotificationRepository>(
  (ref) => NotificationRepositoryImpl(ref.watch(notificationRemoteDataSourceProvider)),
);

// ───────────────────────── presentation ─────────────────────────

/// Version counter bumped after every mutation (read / read-all / delete)
/// — the single event that refreshes the loaded pages and the bell badge
/// together (same pattern as `favoritesVersionProvider`).
final notificationsVersionProvider = StateProvider<int>((ref) => 0);

/// Args of one notifications page — the filter travels with the page, so
/// «المزيد» and «غير المقروءة فقط» accumulate as separate family entries.
typedef NotificationsQuery = ({int page, bool unreadOnly});

/// One page of the member's notifications. `autoDispose`: a closed screen
/// releases its payload; every mutation bumps [notificationsVersionProvider],
/// which this provider watches, so all loaded pages refetch together.
final notificationsListProvider = FutureProvider.autoDispose
    .family<PagedResult<AppNotification>, NotificationsQuery>(
        (ref, query) async {
  ref.watch(notificationsVersionProvider);
  final result = await ref.watch(notificationRepositoryProvider).list(
        page: query.page,
        unreadOnly: query.unreadOnly,
      );
  return result.when(
    success: (paged) => paged,
    onFailure: (failure) => throw failure, // keeps the typed Failure
  );
});

/// Unread badge count — guests get 0 without a request (rule #1: a guest
/// never touches a member-only endpoint). Watching the session makes the
/// count refetch the moment sign-in changes.
final unreadCountProvider = FutureProvider<int>((ref) async {
  ref.watch(notificationsVersionProvider);
  if (!ref.watch(authSessionProvider).isAuthenticated) return 0;
  final result = await ref.watch(notificationRepositoryProvider).unreadCount();
  return result.when(
    success: (count) => count,
    onFailure: (failure) => throw failure, // keeps the typed Failure
  );
});
