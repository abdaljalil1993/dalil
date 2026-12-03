import '../../../../core/error/failures.dart';
import '../../../../core/error/result.dart';
import '../../../businesses/domain/entities/paged_result.dart';
import '../../domain/entities/app_notification.dart';
import '../../domain/repositories/notification_repository.dart';
import '../datasources/notification_remote_data_source.dart';

class NotificationRepositoryImpl implements NotificationRepository {
  final NotificationRemoteDataSource _remoteDataSource;

  NotificationRepositoryImpl(this._remoteDataSource);

  @override
  Future<Result<PagedResult<AppNotification>>> list({
    int page = 1,
    int limit = 50,
    bool unreadOnly = false,
  }) async {
    try {
      final paged = await _remoteDataSource.list(
        page: page,
        limit: limit,
        unreadOnly: unreadOnly,
      );
      return Success(PagedResult(
        items: paged.items.map((dto) => dto.toEntity()).toList(),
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
  Future<Result<int>> unreadCount() async {
    try {
      return Success(await _remoteDataSource.unreadCount());
    } on Failure catch (f) {
      return FailureResult(f);
    } catch (e) {
      return FailureResult(Failure(message: e.toString()));
    }
  }

  @override
  Future<Result<void>> markRead(String id) async {
    try {
      await _remoteDataSource.markRead(id);
      return Success(null);
    } on Failure catch (f) {
      return FailureResult(f);
    } catch (e) {
      return FailureResult(Failure(message: e.toString()));
    }
  }

  @override
  Future<Result<void>> markAllRead() async {
    try {
      await _remoteDataSource.markAllRead();
      return Success(null);
    } on Failure catch (f) {
      return FailureResult(f);
    } catch (e) {
      return FailureResult(Failure(message: e.toString()));
    }
  }

  @override
  Future<Result<void>> remove(String id) async {
    try {
      await _remoteDataSource.remove(id);
      return Success(null);
    } on Failure catch (f) {
      return FailureResult(f);
    } catch (e) {
      return FailureResult(Failure(message: e.toString()));
    }
  }
}
