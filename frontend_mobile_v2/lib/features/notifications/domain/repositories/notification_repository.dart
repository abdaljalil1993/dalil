import '../../../../core/error/result.dart';
import '../entities/app_notification.dart';
import '../../../businesses/domain/entities/paged_result.dart';

/// The signed-in member's notifications (`/notifications`).
///
/// Every operation here is a non-sensitive read/write (§5) → repository
/// directly, no UseCase: nothing here is money, auth, or moderation.
abstract class NotificationRepository {
  /// One page of notifications (`GET /notifications`).
  /// [unreadOnly] maps onto the server's `unread=true` query.
  Future<Result<PagedResult<AppNotification>>> list({
    int page = 1,
    int limit = 50,
    bool unreadOnly = false,
  });

  /// Unread badge count (`GET /notifications/unread-count` → `{count}`).
  Future<Result<int>> unreadCount();

  /// Mark one notification as read (`PATCH /notifications/{id}/read`).
  Future<Result<void>> markRead(String id);

  /// Mark every notification as read (`PATCH /notifications/read-all`).
  Future<Result<void>> markAllRead();

  /// Delete one notification (`DELETE /notifications/{id}`).
  Future<Result<void>> remove(String id);
}
