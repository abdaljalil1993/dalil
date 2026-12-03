import 'package:dalilak_mobile/core/error/failures.dart';
import 'package:dalilak_mobile/core/error/result.dart';
import 'package:dalilak_mobile/core/network/api_envelope.dart';
import 'package:dalilak_mobile/features/businesses/domain/entities/paged_result.dart';
import 'package:dalilak_mobile/features/notifications/data/datasources/notification_remote_data_source.dart';
import 'package:dalilak_mobile/features/notifications/data/models/notification_dto.dart';
import 'package:dalilak_mobile/features/notifications/data/repositories/notification_repository_impl.dart';
import 'package:dalilak_mobile/features/notifications/notifications.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockNotificationDataSource extends Mock
    implements NotificationRemoteDataSource {}

/// In-memory repository: records every call, answers instantly. Lets the
/// screen tests drive taps/filter/swipes without a network layer.
class _FakeNotificationRepository implements NotificationRepository {
  _FakeNotificationRepository({this.items = const [], this.failDelete = false});

  final List<AppNotification> items;
  final bool failDelete;

  final List<({int page, bool unreadOnly})> listCalls = [];
  final List<String> readCalls = [];
  final List<String> deleted = [];
  int markAllCalls = 0;

  @override
  Future<Result<PagedResult<AppNotification>>> list({
    int page = 1,
    int limit = 50,
    bool unreadOnly = false,
  }) async {
    listCalls.add((page: page, unreadOnly: unreadOnly));
    return Success(PagedResult(items: items, total: items.length));
  }

  @override
  Future<Result<int>> unreadCount() async => Success(items.length);

  @override
  Future<Result<void>> markRead(String id) async {
    readCalls.add(id);
    return const Success<void>(null);
  }

  @override
  Future<Result<void>> markAllRead() async {
    markAllCalls++;
    return const Success<void>(null);
  }

  @override
  Future<Result<void>> remove(String id) async {
    if (failDelete) return const FailureResult(Failure(message: 'server down'));
    deleted.add(id);
    return const Success<void>(null);
  }
}

AppNotification _notification({
  String id = '7',
  String title = 'تم قبول نشاطك',
  String? body = 'أصبح نشاطك ظاهراً في الدليل',
  bool isRead = false,
  String type = 'business_approved',
  String? slug,
  DateTime? createdAt,
}) =>
    AppNotification(
      id: id,
      type: type,
      title: title,
      body: body,
      isRead: isRead,
      data: slug == null ? null : {'businessId': 42, 'slug': slug},
      createdAt: createdAt ?? DateTime.now(),
    );

void main() {
  // ───────────────────────── DTO → entity ─────────────────────────

  group('NotificationDto', () {
    test('numeric id becomes a string and data.slug survives', () {
      final entity = NotificationDto.fromJson(const {
        'id': 7,
        'type': 'business_approved',
        'title': 'تم قبول نشاطك',
        'body': 'أصبح ظاهراً',
        'isRead': false,
        'data': {'businessId': 42, 'slug': 'clinic-al-nour'},
        'createdAt': '2026-12-01T10:00:00.000Z',
      }).toEntity();

      expect(entity.id, '7');
      expect(entity.businessSlug, 'clinic-al-nour');
      expect(entity.isRead, isFalse);
      expect(entity.createdAt.isUtc, isFalse); // normalized to local time
    });

    test('missing fields fall back to safe defaults', () {
      final entity = NotificationDto.fromJson(const {}).toEntity();

      expect(entity.id, '');
      expect(entity.type, 'system'); // the backend's own default
      expect(entity.title, '');
      expect(entity.body, isNull);
      expect(entity.isRead, isFalse);
      expect(entity.businessSlug, isNull);
      expect(entity.data, isNull);
    });

    test('a row without a slug has no deep link', () {
      final entity = NotificationDto.fromJson(const {
        'id': 3,
        'type': 'system',
        'title': 'صيانة',
        'data': null,
      }).toEntity();

      expect(entity.businessSlug, isNull);
    });
  });

  // ───────────────────────── repository ─────────────────────────

  group('NotificationRepositoryImpl', () {
    late _MockNotificationDataSource ds;

    setUp(() => ds = _MockNotificationDataSource());

    const row = <String, dynamic>{
      'id': 7,
      'type': 'business_approved',
      'title': 'تم قبول نشاطك',
      'isRead': false,
      'data': {'slug': 'clinic-al-nour'},
      'createdAt': '2026-12-01T10:00:00.000Z',
    };

    test('maps rows to entities, keeps the meta, forwards the filter', () async {
      when(() => ds.list(page: 2, limit: 50, unreadOnly: true)).thenAnswer(
        (_) async => Paged(
          items: [NotificationDto.fromJson(row)],
          meta: ApiMeta(
            total: 9,
            page: 2,
            limit: 50,
            totalPages: 1,
            hasNext: false,
          ),
        ),
      );

      final result = await NotificationRepositoryImpl(ds)
          .list(page: 2, unreadOnly: true);

      expect(result.isSuccess, isTrue);
      final paged = result.dataOrNull!;
      expect(paged.items.single.id, '7');
      expect(paged.items.single.businessSlug, 'clinic-al-nour');
      expect(paged.total, 9);
      verify(() => ds.list(page: 2, limit: 50, unreadOnly: true)).called(1);
    });

    test('unreadCount surfaces the envelope count', () async {
      when(() => ds.unreadCount()).thenAnswer((_) async => 4);

      final result = await NotificationRepositoryImpl(ds).unreadCount();

      expect(result.dataOrNull, 4);
    });

    test('a data-source Failure passes through untouched', () async {
      when(() => ds.markRead('7'))
          .thenThrow(const Failure(message: 'انتهت الجلسة'));

      final result = await NotificationRepositoryImpl(ds).markRead('7');

      expect(result.isFailure, isTrue);
      expect(result.failureOrNull?.message, 'انتهت الجلسة');
    });
  });

  // ───────────────────────── screen states ─────────────────────────

  group('NotificationsScreen', () {
    Widget wrap(NotificationRepository repo) => ProviderScope(
          overrides: [notificationRepositoryProvider.overrideWithValue(repo)],
          child: const MaterialApp(home: NotificationsScreen()),
        );

    testWidgets('lists cards with title, body and relative time',
        (tester) async {
      await tester.pumpWidget(wrap(_FakeNotificationRepository(items: [
        _notification(),
        _notification(
          id: '8',
          title: 'مراجعة جديدة',
          body: null,
          isRead: true,
          type: 'new_review',
          createdAt: DateTime.now().subtract(const Duration(minutes: 5)),
        ),
      ])));
      await tester.pumpAndSettle();

      expect(find.text('تم قبول نشاطك'), findsOneWidget);
      expect(find.text('أصبح نشاطك ظاهراً في الدليل'), findsOneWidget);
      expect(find.text('الآن'), findsOneWidget);
      expect(find.text('منذ 5 د'), findsOneWidget);
      expect(find.text('مراجعة جديدة'), findsOneWidget); // read card too
    });

    testWidgets('tapping an unread card marks it read', (tester) async {
      final repo = _FakeNotificationRepository(items: [_notification()]);
      await tester.pumpWidget(wrap(repo));
      await tester.pumpAndSettle();

      expect(repo.readCalls, isEmpty);
      await tester.tap(find.text('تم قبول نشاطك'));
      await tester.pump();
      await tester.pump();

      expect(repo.readCalls, contains('7'));
    });

    testWidgets('the unread filter refetches with unread=true',
        (tester) async {
      final repo = _FakeNotificationRepository(items: [_notification()]);
      await tester.pumpWidget(wrap(repo));
      await tester.pumpAndSettle();

      expect(repo.listCalls.single.unreadOnly, isFalse);

      await tester.tap(find.text('غير المقروءة فقط'));
      await tester.pump();
      await tester.pump();

      expect(repo.listCalls.last.unreadOnly, isTrue);
      expect(repo.listCalls, hasLength(2)); // one fetch per filter
    });

    testWidgets('swiping a card deletes it and it stays gone',
        (tester) async {
      final repo = _FakeNotificationRepository(items: [_notification()]);
      await tester.pumpWidget(wrap(repo));
      await tester.pumpAndSettle();

      // Scoped by key: SnackBar embeds a Dismissible of its own, so a
      // bare find.byType would also match it.
      const card = ValueKey('notification-7');
      await tester.fling(find.byKey(card), const Offset(-300, 0), 1000);
      await tester.pumpAndSettle();

      expect(repo.deleted, contains('7'));
      expect(find.byKey(card), findsNothing); // dropped, not refetched
    });

    testWidgets('a failed delete snaps the card back with an explanation',
        (tester) async {
      final repo =
          _FakeNotificationRepository(items: [_notification()], failDelete: true);
      await tester.pumpWidget(wrap(repo));
      await tester.pumpAndSettle();

      // Scoped by key — SnackBar embeds a Dismissible of its own.
      const card = ValueKey('notification-7');
      await tester.fling(find.byKey(card), const Offset(-300, 0), 1000);
      await tester.pumpAndSettle();

      expect(find.byKey(card), findsOneWidget); // still there
      expect(find.text('تعذّر حذف الإشعار — حاول مجدداً'), findsOneWidget);
      expect(repo.deleted, isEmpty);

      // Let the snackbar's timer finish so no timer outlives the test.
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    });

    testWidgets('empty list explains itself instead of spinning',
        (tester) async {
      await tester.pumpWidget(wrap(_FakeNotificationRepository()));
      await tester.pumpAndSettle();

      expect(find.text('لا توجد إشعارات بعد'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });

    testWidgets('a failed page offers a retry', (tester) async {
      await tester.pumpWidget(ProviderScope(
        overrides: [
          notificationsListProvider((page: 1, unreadOnly: false)).overrideWith(
            (ref) async {
              throw Failure(message: 'تعذّر تحميل الإشعارات');
            },
          ),
        ],
        child: const MaterialApp(home: NotificationsScreen()),
      ));
      await tester.pumpAndSettle();

      expect(find.text('تعذّر تحميل الإشعارات'), findsOneWidget);
      expect(find.text('إعادة المحاولة'), findsOneWidget);
    });
  });

  // ───────────────────────── bell badge ─────────────────────────

  group('NotificationsBell', () {
    Widget bell(int count) => ProviderScope(
          overrides: [unreadCountProvider.overrideWith((ref) async => count)],
          child: MaterialApp(
            home: Scaffold(
              appBar: AppBar(actions: const [NotificationsBell()]),
            ),
          ),
        );

    testWidgets('paints the unread count', (tester) async {
      await tester.pumpWidget(bell(3));
      await tester.pumpAndSettle();

      expect(find.text('3'), findsOneWidget);
    });

    testWidgets('stays bare at zero (guests and empty inbox)', (tester) async {
      await tester.pumpWidget(bell(0));
      await tester.pumpAndSettle();

      expect(find.text('0'), findsNothing);
      expect(find.textContaining('99+'), findsNothing);
    });
  });
}
