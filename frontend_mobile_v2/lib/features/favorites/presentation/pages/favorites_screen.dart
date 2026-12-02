import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/widgets/status_views.dart';
import '../../../businesses/businesses.dart';
import '../../providers/favorites_providers.dart';

/// The member's saved businesses (`GET /favorites`).
///
/// Pages accumulate as the list is scrolled (each page is its own
/// autoDispose family entry); any toggle bumps `favoritesVersionProvider`
/// and every loaded page refetches — an unhearted card disappears from
/// the list on its own.
class FavoritesScreen extends ConsumerStatefulWidget {
  const FavoritesScreen({super.key});

  @override
  ConsumerState<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends ConsumerState<FavoritesScreen> {
  /// Pages fetched so far — starts at 1, grows with «المزيد».
  List<int> _pages = [1];

  Future<void> _refresh() async {
    final loaded = [..._pages];
    setState(() => _pages = [1]);
    for (final page in loaded) {
      ref.invalidate(favoritesListProvider(page));
    }
  }

  @override
  Widget build(BuildContext context) {
    final pageStates = [
      for (final page in _pages) ref.watch(favoritesListProvider(page)),
    ];
    final first = pageStates.first;

    return Scaffold(
      appBar: AppBar(title: const Text('المفضلة')),
      body: first.when(
        loading: () => const LoadingView(),
        error: (error, _) => ErrorView(
          message: error is Failure ? error.message : 'تعذّر تحميل المفضلة',
          onRetry: () => ref.invalidate(favoritesListProvider(_pages.first)),
        ),
        data: (firstPage) {
          if (firstPage.items.isEmpty) {
            return const EmptyView(
              message: 'لم تحفظ أي نشاط بعد — اضغط القلب في أي نشاط ليظهر هنا',
              icon: Icons.favorite_border_rounded,
            );
          }

          // Concatenate page 1 with every page loaded so far.
          final items = [...firstPage.items];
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
                onPressed: () => ref.invalidate(favoritesListProvider(pageIndex)),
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
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
              children: [
                for (final business in items) ...[
                  BusinessCard(business: business),
                  const SizedBox(height: 10),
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
      ),
    );
  }
}
