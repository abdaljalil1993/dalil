import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/prefs/prefs_providers.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/access_guard.dart';
import '../../../../core/widgets/dalilak_app_bar.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../core/widgets/scroll_reveal.dart';
import '../../../../core/widgets/skeletons.dart';
import '../../../../core/widgets/status_views.dart';
import '../../../businesses/businesses.dart';
import '../../../catalog/catalog.dart';
import '../../../notifications/notifications.dart';
import '../../domain/entities/home_feed.dart';
import '../../providers/home_providers.dart';
import '../widgets/ad_carousel.dart';
import '../widgets/business_section.dart';
import '../widgets/category_grid.dart';
import '../widgets/hero_search_bar.dart';
import '../widgets/quick_services.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final homeFeedAsync = ref.watch(homeFeedProvider);

    return Scaffold(
      appBar: DalilakAppBar(
        actions: [
          IconButton(
            onPressed: () => AccessGuard.of(context, ref,
                action: () async => context.push(AppRoutes.notifications)),
            icon: const NotificationsBell(),
            tooltip: 'الإشعارات',
          ),
          const _CityButton(),
        ],
      ),
      body: AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          switchInCurve: Curves.easeOut,
          child: homeFeedAsync.when(
            data: (feed) => RefreshIndicator(
          onRefresh: () async => ref.invalidate(homeFeedProvider),
          child: ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              // Sections enter as a wave: each block fades/slides in when
              // it scrolls into view (staggered by `index`).
              // Hero Search Bar
              const ScrollReveal(
                index: 0,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(20, 16, 20, 8),
                  child: HeroSearchBar(),
                ),
              ),

              // Ad Carousel (if any)
              if (feed.adBanners.isNotEmpty) ...[
                const SizedBox(height: 16),
                ScrollReveal(
                  index: 1,
                  child: AdCarousel(banners: feed.adBanners),
                ),
              ],

              // Quick Services
              if (feed.offers != null ||
                  feed.onDutyPharmaciesCount != null ||
                  feed.onDutyPharmaciesCount! > 0) ...[
                const SizedBox(height: 20),
                ScrollReveal(
                  index: 2,
                  child: QuickServices(
                    offersCount: feed.offers?.length ?? 0,
                    pharmaciesCount: feed.onDutyPharmaciesCount ?? 0,
                  ),
                ),
              ],

              // Categories
              if (feed.categories.isNotEmpty)
                ScrollReveal(
                  index: 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 24),
                      SectionHeader(
                        title: 'التصنيفات',
                        onSeeAll: () => context.go(AppRoutes.categories),
                      ),
                      const SizedBox(height: 12),
                      CategoryGrid(categories: feed.categories),
                    ],
                  ),
                ),

              // Featured Businesses
              if (feed.featured.isNotEmpty)
                ScrollReveal(
                  index: 4,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 24),
                      BusinessSection(
                        title: BusinessListKind.featured.title,
                        businesses: feed.featured,
                        onSeeAll: () => context
                            .push(AppRoutes.businessList(BusinessListKind.featured)),
                      ),
                    ],
                  ),
                ),

              // Top Rated
              if (feed.topRated.isNotEmpty)
                ScrollReveal(
                  index: 5,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 24),
                      BusinessSection(
                        title: BusinessListKind.topRated.title,
                        businesses: feed.topRated,
                        onSeeAll: () => context
                            .push(AppRoutes.businessList(BusinessListKind.topRated)),
                      ),
                    ],
                  ),
                ),

              // Newest
              if (feed.newest.isNotEmpty)
                ScrollReveal(
                  index: 6,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 24),
                      BusinessSection(
                        title: BusinessListKind.newest.title,
                        businesses: feed.newest,
                        onSeeAll: () => context
                            .push(AppRoutes.businessList(BusinessListKind.newest)),
                      ),
                    ],
                  ),
                ),

              // Stats (optional)
              if (feed.stats != null) ...[
                const SizedBox(height: 32),
                ScrollReveal(
                  index: 7,
                  child: _StatsCard(stats: feed.stats!),
                ),
              ],
            ],
          ),
        ),
        loading: () => const HomeSkeleton(),
        error: (error, stack) => ErrorView(
          // Failure carries the API's own message — show it clean.
          message: error is Failure ? error.message : 'حدث خطأ غير متوقع',
          onRetry: () => ref.invalidate(homeFeedProvider),
        ),
          ),
      ),
    );
  }
}

class _StatsCard extends StatelessWidget {
  final HomeStats stats;

  const _StatsCard({required this.stats});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppColors.gradientSoft,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _StatItem(
            icon: Icons.store,
            label: 'نشاط',
            value: _formatNumber(stats.businessCount),
            theme: theme,
          ),
          _StatItem(
            icon: Icons.star,
            label: 'تقييم',
            value: _formatNumber(stats.reviewCount),
            theme: theme,
          ),
          _StatItem(
            icon: Icons.location_city,
            label: 'مدينة',
            value: _formatNumber(stats.cityCount),
            theme: theme,
          ),
        ],
      ),
    );
  }

  String _formatNumber(int number) {
    if (number >= 1000000) {
      return '${(number / 1000000).toStringAsFixed(1)}م';
    } else if (number >= 1000) {
      return '${(number / 1000).toStringAsFixed(1)}ألف';
    }
    return number.toString();
  }
}

class _StatItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final ThemeData theme;

  const _StatItem({
    required this.icon,
    required this.label,
    required this.value,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: AppColors.primary, size: 28),
        const SizedBox(height: 8),
        Text(
          value,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
            color: AppColors.primary,
          ),
        ),
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.hintColor,
          ),
        ),
      ],
    );
  }
}

/// Shows the city everything is scoped to («كل سوريا» when none is
/// chosen) and opens the picker on tap. The label fills in as soon as
/// `citiesProvider` resolves; until then it degrades to the icon.
class _CityButton extends ConsumerWidget {
  const _CityButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cityId = ref.watch(defaultCityIdProvider);
    final cities = ref.watch(citiesProvider).valueOrNull;
    final locale = ref.watch(localeProvider).languageCode;

    String? name;
    if (cityId == null) {
      name = 'كل سوريا';
    } else if (cities != null) {
      for (final city in cities) {
        if (city.id == cityId) {
          name = city.localizedName(locale);
          break;
        }
      }
    }

    return Tooltip(
      message: 'اختر المدينة',
      child: Pressable(
        onTap: () => showCityPicker(context),
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.location_on_outlined, size: 18),
              if (name != null) ...[
                const SizedBox(width: 4),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 90),
                  child: Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
