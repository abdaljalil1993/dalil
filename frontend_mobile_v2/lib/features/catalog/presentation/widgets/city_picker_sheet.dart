import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/prefs/prefs_providers.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_theme.dart';
import '../../providers/catalog_providers.dart';

/// Opens the city picker as a modal bottom sheet.
Future<void> showCityPicker(BuildContext context) => showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (_) => const CityPickerSheet(),
    );

/// Choose the city everything is scoped to — home feed, search results
/// and the lists all read `defaultCityIdProvider`.
///
/// `null` is a real choice («كل سوريا»): the backend then serves the
/// all-cities feed, so the first row can always restore it.
class CityPickerSheet extends ConsumerWidget {
  const CityPickerSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final locale = ref.watch(localeProvider).languageCode;
    final selectedId = ref.watch(defaultCityIdProvider);
    final citiesAsync = ref.watch(citiesProvider);

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 4, 24, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'اختر المدينة',
            style: theme.textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            'تُطابق النتائج والخلاصة مع مدينتك',
            style: theme.textTheme.bodySmall?.copyWith(color: theme.hintColor),
          ),
          const SizedBox(height: 16),
          citiesAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (error, stack) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Column(
                children: [
                  Text('تعذّر جلب المدن',
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(color: theme.hintColor)),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: () => ref.invalidate(citiesProvider),
                    icon: const Icon(Icons.refresh, size: 18),
                    label: const Text('إعادة المحاولة'),
                  ),
                ],
              ),
            ),
            data: (cities) => Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  _CityRow(
                    icon: Icons.public_rounded,
                    title: 'كل سوريا',
                    subtitle: 'عرض أنشطة كل المدن',
                    selected: selectedId == null,
                    onTap: () {
                      ref.read(defaultCityIdProvider.notifier).setCity(null);
                      Navigator.pop(context);
                    },
                  ),
                  for (final city in cities)
                    _CityRow(
                      icon: Icons.location_on_outlined,
                      title: city.localizedName(locale),
                      subtitle: city.businessCount > 0
                          ? '${city.businessCount} نشاط'
                          : null,
                      selected: selectedId == city.id,
                      onTap: () {
                        ref
                            .read(defaultCityIdProvider.notifier)
                            .setCity(city.id);
                        Navigator.pop(context);
                      },
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// One selectable city row — the press feedback follows the app-wide
/// motion language (CONVENTIONS_AR.md §11).
class _CityRow extends StatelessWidget {
  const _CityRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = AppColors.primary;

    return Pressable(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.08) : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? color : theme.dividerColor,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, size: 22, color: selected ? color : theme.hintColor),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: theme.hintColor),
                    ),
                  ],
                ],
              ),
            ),
            if (selected)
              Icon(Icons.check_circle_rounded, size: 20, color: color),
          ],
        ),
      ),
    );
  }
}
