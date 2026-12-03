import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_envelope.dart';
import '../models/notification_dto.dart';

class NotificationRemoteDataSource {
  final ApiClient _api;

  NotificationRemoteDataSource(this._api);

  /// `GET /notifications` — one page of the member's notifications.
  /// `unreadOnly` maps onto the server's `unread=true` filter.
  Future<Paged<NotificationDto>> list({
    int page = 1,
    int limit = 50,
    bool unreadOnly = false,
  }) async {
    final result = await _api.getPaged<NotificationDto>(
      ApiEndpoints.notifications,
      query: {
        'page': page,
        'limit': limit,
        if (unreadOnly) 'unread': 'true',
      },
      parse: (raw) => NotificationDto.fromJson(raw as Map<String, dynamic>),
    );

    return result.when(
      success: (paged) => paged,
      onFailure: (failure) => throw failure, // keep the typed Failure
    );
  }

  /// `GET /notifications/unread-count` — envelope `{ count: n }`.
  Future<int> unreadCount() async {
    final result = await _api.get<int>(
      ApiEndpoints.notificationsUnreadCount,
      parse: (raw) => raw is Map ? (raw['count'] as int? ?? 0) : 0,
    );

    return result.when(
      success: (count) => count,
      onFailure: (failure) => throw failure, // keep the typed Failure
    );
  }

  /// `PATCH /notifications/{id}/read` — no response payload.
  Future<void> markRead(String id) async {
    final result = await _api.patch<void>(ApiEndpoints.notificationRead(id));

    result.when(
      success: (_) {},
      onFailure: (failure) => throw failure, // keep the typed Failure
    );
  }

  /// `PATCH /notifications/read-all` — no response payload.
  Future<void> markAllRead() async {
    final result = await _api.patch<void>(ApiEndpoints.notificationsReadAll);

    result.when(
      success: (_) {},
      onFailure: (failure) => throw failure, // keep the typed Failure
    );
  }

  /// `DELETE /notifications/{id}` — no response payload.
  Future<void> remove(String id) async {
    final result = await _api.delete<void>(ApiEndpoints.notificationById(id));

    result.when(
      success: (_) {},
      onFailure: (failure) => throw failure, // keep the typed Failure
    );
  }
}
