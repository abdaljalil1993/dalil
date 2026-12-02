import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/status_views.dart';
import '../../domain/entities/business.dart';
import '../../providers/business_providers.dart';
import '../state/admin_review_controller.dart';

/// Admin moderation queue — approve / reject pending businesses.
///
/// Three tabs share one screen: `GET /businesses/admin/all?status=…` per
/// tab (autoDispose family → a closed screen releases the payloads).
/// A decision runs through [SetBusinessStatusUseCase] (audited write §5),
/// then the affected tabs are invalidated so the card moves on its own.
///
/// Guarded twice: the router redirect bounces non-admins, and the server
/// answers 403 regardless (defense in depth).
class AdminReviewScreen extends ConsumerWidget {
  const AdminReviewScreen({super.key});

  static const _tabs = [
    ('pending', 'معلّقة'),
    ('approved', 'مقبولة'),
    ('rejected', 'مرفوضة'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return DefaultTabController(
      length: _tabs.length,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('مراجعة الأنشطة'),
          bottom: TabBar(
            tabs: [for (final (_, label) in _tabs) Tab(text: label)],
          ),
        ),
        body: TabBarView(
          children: [
            for (final (status, _) in _tabs) _ReviewTab(status: status),
          ],
        ),
      ),
    );
  }
}

// ───────────────────────────── one status tab ─────────────────────────────

class _ReviewTab extends ConsumerWidget {
  const _ReviewTab({required this.status});

  /// `pending` | `approved` | `rejected`.
  final String status;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(adminBusinessesProvider(status));

    return async.when(
      loading: () => const LoadingView(),
      error: (error, _) => ErrorView(
        message: error is Failure ? error.message : 'تعذّر تحميل القائمة',
        onRetry: () => ref.invalidate(adminBusinessesProvider(status)),
      ),
      data: (paged) {
        if (paged.items.isEmpty) {
          return EmptyView(
            message: switch (status) {
              'pending' => 'لا طلبات بانتظار المراجعة',
              'approved' => 'لا أنشطة مقبولة بعد',
              _ => 'لا أنشطة مرفوضة',
            },
            icon: status == 'pending'
                ? Icons.task_alt_rounded
                : Icons.inbox_outlined,
          );
        }
        return RefreshIndicator(
          onRefresh: () async => ref.invalidate(adminBusinessesProvider(status)),
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
            physics: const AlwaysScrollableScrollPhysics(),
            itemCount: paged.items.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, i) => _ReviewCard(
              business: paged.items[i],
              status: status,
            ),
          ),
        );
      },
    );
  }
}

// ───────────────────────────── one business ─────────────────────────────

class _ReviewCard extends ConsumerWidget {
  const _ReviewCard({required this.business, required this.status});

  final Business business;

  /// The tab this card lives in — also the provider to invalidate after
  /// a decision (the card then reappears under its new status).
  final String status;

  static const _statusLabels = {
    'pending': 'بانتظار المراجعة',
    'approved': 'مقبول',
    'rejected': 'مرفوض',
    'suspended': 'موقوف',
  };

  static const _statusColors = {
    'pending': AppColors.warning,
    'approved': AppColors.success,
    'rejected': AppColors.error,
    'suspended': AppColors.info,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final action = ref.watch(adminReviewControllerProvider);
    final busy = action is AdminReviewLoading && action.id == business.id;

    ref.listen(adminReviewControllerProvider, (previous, next) {
      // Errors surface once, here — the card itself stays put so the
      // admin can retry the same decision.
      if (next is AdminReviewError && previous is! AdminReviewError) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(next.message),
          backgroundColor: AppColors.error,
        ));
      }
    });

    final color = _statusColors[status] ?? AppColors.info;

    return AppCard(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── name + status chip ──
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    business.name,
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    _statusLabels[status] ?? status,
                    style: theme.textTheme.labelSmall
                        ?.copyWith(color: color, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),

            // ── category · city · date ──
            Text(
              '${business.category.name} · ${business.city.name}'
              '  ·  ${_date(business.createdAt)}',
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: theme.hintColor),
            ),

            if (business.description != null &&
                business.description!.trim().isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                business.description!.trim(),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium,
              ),
            ],

            // ── decision bar (pending only) ──
            if (status == 'pending') ...[
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton.icon(
                    onPressed: busy
                        ? null
                        : () => _decide(ref, 'rejected', withNote: true),
                    icon: const Icon(Icons.close_rounded, size: 18),
                    label: const Text('رفض'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.error,
                      side: BorderSide(
                          color: AppColors.error.withValues(alpha: 0.5)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  FilledButton.icon(
                    onPressed: busy ? null : () => _decide(ref, 'approved'),
                    icon: busy
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(Icons.check_rounded, size: 18),
                    label: const Text('قبول'),
                    style: FilledButton.styleFrom(
                        backgroundColor: AppColors.success),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Runs the decision. `withNote` opens the optional-reason sheet first
  /// (rejections may carry an `adminNote` the owner will see).
  Future<void> _decide(WidgetRef ref, String newStatus,
      {bool withNote = false}) async {
    // Captured BEFORE any await — a context used across an async gap is
    // a lint (and a real hazard if the screen closed meanwhile).
    final messenger = ScaffoldMessenger.of(ref.context);

    String? note;
    if (withNote) {
      note = await _askReason(ref.context);
      if (note == null) return; // cancelled
    }

    final ok = await ref
        .read(adminReviewControllerProvider.notifier)
        .decide(id: business.id, status: newStatus, adminNote: note);
    if (!ok) return; // error already surfaced by the listener

    // The card left this tab — refresh both the source and the target.
    ref.invalidate(adminBusinessesProvider(status));
    ref.invalidate(adminBusinessesProvider(newStatus));

    messenger.showSnackBar(SnackBar(
      content: Text(newStatus == 'approved'
          ? 'تم قبول «${business.name}»'
          : 'تم رفض «${business.name}»'),
      backgroundColor: AppColors.success,
    ));
  }

  /// Optional rejection reason → `null` when the admin cancels.
  Future<String?> _askReason(BuildContext context) {
    final controller = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('سبب الرفض'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLines: 3,
          maxLength: 2000,
          decoration: const InputDecoration(
            hintText: 'اختياري — يظهر لصاحب النشاط',
            counterText: '',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(controller.text),
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('رفض'),
          ),
        ],
      ),
    ).then((value) {
      controller.dispose();
      return value?.trim().isEmpty ?? true ? null : value!.trim();
    });
  }

  /// `2026-12-02` — the queue reads dates, it doesn't celebrate them.
  static String _date(DateTime dt) {
    final d = dt.toLocal();
    String two(int v) => v.toString().padLeft(2, '0');
    return '${d.year}-${two(d.month)}-${two(d.day)}';
  }
}
