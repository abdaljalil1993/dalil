import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/access_guard.dart';
import '../../providers/favorites_providers.dart';

/// How the heart sits on screen.
enum FavoriteVariant {
  /// White circle floating over a cover image (card, app bar on photos).
  floating,

  /// Bare glyph, tinted by the surrounding surface (details info row).
  plain,
}

/// The favorite heart — optimistic like the web's `FavoriteButton`:
/// the tap flips instantly, the server's answer is the final word, and
/// a failure rolls back with a red snackbar. Guests get the sign-in
/// sheet first and the action resumes after signing in (rule #1).
///
/// State lives in [favoriteStatesProvider], NOT in this widget: the
/// home sections overlap (the same business appears in ✨مميّز AND
/// 🆕الأحدث), so one tap must repaint every card of that business —
/// the shared map does exactly that, instantly and everywhere.
class FavoriteButton extends ConsumerWidget {
  const FavoriteButton({
    super.key,
    required this.businessId,
    this.initial = false,
    this.variant = FavoriteVariant.floating,
    this.size = 18,
  });

  final String businessId;

  /// `business.isFavorite` / `viewer.isFavorite` — the paint used until
  /// the member first touches a heart for this business.
  final bool initial;
  final FavoriteVariant variant;
  final double size;

  Future<void> _toggle(WidgetRef ref, BuildContext context) async {
    // Captured before any await — a context/ref across an async gap is
    // a lint (and a real hazard if the screen closed meanwhile). Both
    // notifiers are root providers, so they outlive this widget.
    final messenger = ScaffoldMessenger.of(context);
    final states = ref.read(favoriteStatesProvider.notifier);
    final version = ref.read(favoritesVersionProvider.notifier);

    final previous = ref.read(favoriteStatesProvider)[businessId] ?? initial;
    final next = !previous;

    // Optimistic: every card showing this business repaints at once.
    states.state = {...states.state, businessId: next};

    final result =
        await ref.read(favoriteRepositoryProvider).toggleFavorite(businessId);

    result.when(
      success: (isFavorite) {
        states.state = {...states.state, businessId: isFavorite};
        version.state++; // every loaded favorites page refetches
      },
      onFailure: (failure) {
        states.state = {...states.state, businessId: previous}; // rollback
        messenger.showSnackBar(SnackBar(
          content: Text(failure.message),
          backgroundColor: AppColors.error,
        ));
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Shared overlay wins over the fetched seed — one tap, all copies.
    final favorite = ref.watch(favoriteStatesProvider)[businessId] ?? initial;

    final heart = Icon(
      favorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
      size: size,
      color: favorite
          ? AppColors.error
          : (variant == FavoriteVariant.floating
              ? const Color(0xFF344054)
              : Theme.of(context).colorScheme.outline),
    );

    final child = variant == FavoriteVariant.floating
        ? Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.92),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.12),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Center(child: heart),
          )
        : heart;

    return IconButton(
      onPressed: () =>
          AccessGuard.of(context, ref, action: () => _toggle(ref, context)),
      tooltip: favorite ? 'إزالة من المفضلة' : 'أضف إلى المفضلة',
      padding: EdgeInsets.zero,
      constraints: variant == FavoriteVariant.floating
          ? const BoxConstraints(minWidth: 36, minHeight: 36)
          : null,
      icon: child,
    );
  }
}
