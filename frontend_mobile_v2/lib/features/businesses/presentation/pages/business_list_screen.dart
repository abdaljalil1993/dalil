import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/widgets/status_views.dart';
import '../../providers/business_providers.dart';
import '../widgets/business_card.dart';

/// The three home sections that expose a «عرض الكل» list — each maps
/// onto one contract of `GET /businesses`. The enum is the single
/// source of the section titles (the home section reads them from here),
/// so a title can never drift from the list it opens.
enum BusinessListKind {
  featured('✨ مميّز', featuredOnly: true),
  topRated('⭐ الأعلى تقييماً', sort: 'rating'),
  newest('🆕 الأحدث', sort: 'newest');

  const BusinessListKind(this.title, {this.sort, this.featuredOnly = false});

  /// Section header text — shared with the home section linking here.
  final String title;

  /// API sort (`rating`/`newest`); null → server default (relevance).
  final String? sort;

  /// Only featured businesses (`featured=true`).
  final bool featuredOnly;

  /// Path parameter → kind; unknown values → null (router sends home).
  static BusinessListKind? parse(String? name) {
    for (final kind in values) {
      if (kind.name == name) return kind;
    }
    return null;
  }
}

/// The full list behind a home section's «عرض الكل» — `GET /businesses`
/// with that section's filter/sort, accumulated pages, pull-to-refresh.
/// Cards reuse the shared favorite heart, so one tap lights every copy.
class BusinessListScreen extends ConsumerStatefulWidget {
  const BusinessListScreen({super.key, required this.kind});

  final BusinessListKind kind;

  @override
  ConsumerState<BusinessListScreen> createState() => _BusinessListScreenState();
}

class _BusinessListScreenState extends ConsumerState<BusinessListScreen> {
  /// Pages fetched so far — starts at 1, grows with «المزيد».
  List<int> _pages = [1];

  BrowseQuery _query(int page) => (
        sort: widget.kind.sort,
        featuredOnly: widget.kind.featuredOnly,
        page: page,
      );

  Future<void> _refresh() async {
    final loaded = [..._pages];
    setState(() => _pages = [1]);
    for (final page in loaded) {
      ref.invalidate(browseBusinessesProvider(_query(page)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final pageStates = [
      for (final page in _pages) ref.watch(browseBusinessesProvider(_query(page))),
    ];
    final first = pageStates.first;

    return Scaffold(
      appBar: AppBar(title: Text(widget.kind.title)),
      body: first.when(
        loading: () => const LoadingView(),
        error: (error, _) => ErrorView(
          message: error is Failure ? error.message : 'تعذّر تحميل القائمة',
          onRetry: () =>
              ref.invalidate(browseBusinessesProvider(_query(_pages.first))),
        ),
        data: (firstPage) {
          if (firstPage.items.isEmpty) {
            return const EmptyView(
              message: 'لا توجد نشاطات في هذه القائمة بعد',
              icon: Icons.storefront_rounded,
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
                onPressed: () =>
                    ref.invalidate(browseBusinessesProvider(_query(pageIndex))),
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
