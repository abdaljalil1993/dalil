import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/status_views.dart';
import '../../../businesses/domain/entities/paged_result.dart';
import '../../domain/entities/app_notification.dart';
import '../../providers/notifications_providers.dart';

/// The member's notifications (`GET /notifications`).
///
/// Pages accumulate like the favorites screen; every mutation (read /
/// read-all / delete) bumps `notificationsVersionProvider` so the loaded
/// pages and the bell badge refetch together. Tapping a card marks it
/// read and follows its `data.slug` deep link when the server attached
/// one; swiping deletes it (a failed delete snaps the card back).
class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  /// Pages fetched so far — starts at 1, grows with «المزيد».
  List<int> _pages = [1];

  /// «غير المقروءة فقط» — switching resets the accumulation to page 1.
  bool _unreadOnly = false;

  /// Ids already deleted by a swipe — the tree drops them the moment the
  /// dismiss animation ends, before the version-bump refetch lands.
  final Set<String> _dismissed = {};

  NotificationsQuery _query(int page) =>
      (page: page, unreadOnly: _unreadOnly);

  Future<void> _refresh() async {
    final loaded = [..._pages];
    setState(() => _pages = [1]);
    for (final page in loaded) {
      ref.invalidate(notificationsListProvider(_query(page)));
    }
  }

  /// Open the card: mark it read (badge + list refetch on success), then
  /// follow the server's deep link when it attached a slug.
  void _open(AppNotification n) {
    _markRead(n);
    final slug = n.businessSlug;
    if (slug != null) context.push(AppRoutes.business(slug));
  }

  Future<void> _markRead(AppNotification n) async {
    if (n.isRead) return;
    final result =
        await ref.read(notificationRepositoryProvider).markRead(n.id);
    if (!mounted || !result.isSuccess) return;
    ref.read(notificationsVersionProvider.notifier).state++;
  }

  Future<void> _markAllRead() async {
    final result =
        await ref.read(notificationRepositoryProvider).markAllRead();
    if (!mounted) return;
    if (result.isSuccess) {
      ref.read(notificationsVersionProvider.notifier).state++;
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تعذّر تعليم الإشعارات كمقروءة')),
      );
    }
  }

  /// Runs inside `Dismissible.confirmDismiss`: `true` lets the card play
  /// its exit animation, `false` snaps it back in place.
  Future<bool> _confirmDelete(AppNotification n) async {
    final result = await ref.read(notificationRepositoryProvider).remove(n.id);
    if (!mounted) return false;
    if (result.isSuccess) return true;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('تعذّر حذف الإشعار — حاول مجدداً')),
    );
    return false;
  }

  /// Called after the exit animation: drop the card from the tree and
  /// refresh every loaded page plus the badge.
  void _onDeleted(AppNotification n) {
    if (!mounted) return;
    setState(() => _dismissed.add(n.id));
    ref.read(notificationsVersionProvider.notifier).state++;
  }

  @override
  Widget build(BuildContext context) {
    final pageStates = [
      for (final page in _pages)
        ref.watch(notificationsListProvider(_query(page))),
    ];
    final first = pageStates.first;

    return Scaffold(
      appBar: AppBar(
        title: const Text('الإشعارات'),
        actions: [
          IconButton(
            onPressed: _markAllRead,
            icon: const Icon(Icons.done_all_rounded),
            tooltip: 'تعليم الكل كمقروء',
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Row(
              children: [
                FilterChip(
                  label: const Text('غير المقروءة فقط'),
                  selected: _unreadOnly,
                  onSelected: (selected) => setState(() {
                    _unreadOnly = selected;
                    _pages = [1];
                  }),
                ),
              ],
            ),
          ),
          Expanded(child: _buildList(pageStates, first)),
        ],
      ),
    );
  }

  Widget _buildList(
    List<AsyncValue<PagedResult<AppNotification>>> pageStates,
    AsyncValue<PagedResult<AppNotification>> first,
  ) {
    return first.when(
      loading: () => const LoadingView(),
      error: (error, _) => ErrorView(
        message: error is Failure ? error.message : 'تعذّر تحميل الإشعارات',
        onRetry: () =>
            ref.invalidate(notificationsListProvider(_query(_pages.first))),
      ),
      data: (firstPage) {
        if (firstPage.items.isEmpty) {
          return EmptyView(
            message: _unreadOnly
                ? 'لا توجد إشعارات غير مقروءة'
                : 'لا توجد إشعارات بعد',
            icon: Icons.notifications_none_rounded,
          );
        }

        // Concatenate page 1 with every page loaded so far, skipping the
        // cards a swipe already removed.
        final items = <AppNotification>[
          for (final n in firstPage.items)
            if (!_dismissed.contains(n.id)) n,
        ];
        var hasNext = firstPage.hasNext;
        Widget? footer;

        for (var i = 1; i < pageStates.length; i++) {
          final pageIndex = _pages[i];
          pageStates[i].when(
            loading: () => footer = const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2.4),
                ),
              ),
            ),
            error: (error, _) => footer = TextButton(
              onPressed: () =>
                  ref.invalidate(notificationsListProvider(_query(pageIndex))),
              child: const Text('تعذّر تحميل المزيد — إعادة المحاولة'),
            ),
            data: (page) {
              items.addAll(page.items);
              hasNext = page.hasNext;
            },
          );
        }

        return RefreshIndicator(
          onRefresh: _refresh,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              for (final n in items) ...[
                _NotificationTile(
                  notification: n,
                  onOpen: () => _open(n),
                  confirmDelete: () => _confirmDelete(n),
                  onDeleted: () => _onDeleted(n),
                ),
                const SizedBox(height: 8),
              ],
              if (footer != null)
                footer!
              else if (hasNext)
                Center(
                  child: TextButton(
                    onPressed: () =>
                        setState(() => _pages.add(_pages.last + 1)),
                    child: const Text('المزيد'),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// One notification card: type icon + title/body + relative time, an
/// unread tint/dot, tap to open, swipe (end → start) to delete.
class _NotificationTile extends StatelessWidget {
  const _NotificationTile({
    required this.notification,
    required this.onOpen,
    required this.confirmDelete,
    required this.onDeleted,
  });

  final AppNotification notification;
  final VoidCallback onOpen;
  final Future<bool> Function() confirmDelete;
  final VoidCallback onDeleted;

  @override
  Widget build(BuildContext context) {
    final n = notification;
    final theme = Theme.of(context);
    final style = _styleFor(n.type);

    return Dismissible(
      key: ValueKey('notification-${n.id}'),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) => confirmDelete(),
      onDismissed: (_) => onDeleted(),
      background: Container(
        decoration: BoxDecoration(
          color: AppColors.error,
          borderRadius: BorderRadius.circular(16),
        ),
        alignment: Alignment.center,
        child: const Icon(Icons.delete_outline_rounded, color: Colors.white),
      ),
      child: Material(
        color: n.isRead
            ? theme.cardColor
            : AppColors.primary.withValues(alpha: 0.05),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: n.isRead
                ? theme.dividerColor.withValues(alpha: 0.6)
                : AppColors.primary.withValues(alpha: 0.2),
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onOpen,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: style.color.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(style.icon, color: style.color, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              n.title,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: n.isRead
                                    ? FontWeight.w600
                                    : FontWeight.w800,
                              ),
                            ),
                          ),
                          if (!n.isRead) ...[
                            const SizedBox(width: 8),
                            Container(
                              width: 9,
                              height: 9,
                              decoration: const BoxDecoration(
                                color: AppColors.secondary,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ],
                        ],
                      ),
                      if (n.body != null && n.body!.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          n.body!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.hintColor,
                          ),
                        ),
                      ],
                      const SizedBox(height: 6),
                      Text(
                        _timeAgo(n.createdAt),
                        style: theme.textTheme.labelSmall
                            ?.copyWith(color: theme.hintColor),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Compact Arabic relative time — no timeago package in the project, and
/// a notification only needs «الآن / منذ 3 س / منذ يومين».
String _timeAgo(DateTime time) {
  final diff = DateTime.now().difference(time);
  if (diff.inMinutes < 1) return 'الآن';
  if (diff.inHours < 1) return 'منذ ${diff.inMinutes} د';
  if (diff.inDays < 1) return 'منذ ${diff.inHours} س';
  if (diff.inDays == 1) return 'أمس';
  if (diff.inDays < 30) return 'منذ ${diff.inDays} يوم';
  if (diff.inDays < 365) return 'منذ ${diff.inDays ~/ 30} شهر';
  return 'منذ ${diff.inDays ~/ 365} سنة';
}

/// Icon + accent colour by `NotificationType` — approvals go green,
/// rejections red, the rest keep their own semantic tint.
({IconData icon, Color color}) _styleFor(String type) {
  switch (type) {
    case 'business_rejected' ||
        'listing_rejected' ||
        'claim_rejected' ||
        'promotion_rejected' ||
        'payment_rejected':
      return (icon: Icons.cancel_rounded, color: AppColors.error);
    case 'business_approved' ||
        'listing_approved' ||
        'claim_approved' ||
        'promotion_approved' ||
        'quote_accepted':
      return (icon: Icons.verified_rounded, color: AppColors.success);
    case 'new_review' || 'review_reply':
      return (icon: Icons.star_rounded, color: AppColors.warning);
    case 'new_appointment' || 'appointment_update':
      return (icon: Icons.event_rounded, color: AppColors.info);
    case 'subscription_activated':
      return (icon: Icons.workspace_premium_rounded, color: AppColors.success);
    case 'subscription_expiring':
      return (icon: Icons.hourglass_bottom_rounded, color: AppColors.warning);
    case 'job_application' || 'application_update':
      return (icon: Icons.work_rounded, color: AppColors.info);
    case 'service_request' || 'new_quote':
      return (icon: Icons.handshake_rounded, color: AppColors.primary);
    default:
      return (icon: Icons.notifications_rounded, color: AppColors.primary);
  }
}
