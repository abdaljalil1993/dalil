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
class FavoriteButton extends ConsumerStatefulWidget {
  const FavoriteButton({
    super.key,
    required this.businessId,
    this.initial = false,
    this.variant = FavoriteVariant.floating,
    this.size = 18,
  });

  final String businessId;

  /// `business.isFavorite` / `viewer.isFavorite` — the starting paint.
  final bool initial;
  final FavoriteVariant variant;
  final double size;

  @override
  ConsumerState<FavoriteButton> createState() => _FavoriteButtonState();
}

class _FavoriteButtonState extends ConsumerState<FavoriteButton> {
  late bool _favorite = widget.initial;

  @override
  void didUpdateWidget(covariant FavoriteButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Fresh server data arriving (refetch) repaints the heart — unless
    // only our own optimistic value differs, which we keep until the
    // toggle resolves.
    if (oldWidget.initial != widget.initial) {
      _favorite = widget.initial;
    }
  }

  Future<void> _toggle() async {
    if (!mounted) return;
    // Captured before the await — a context across an async gap is a
    // lint (and a real hazard if the screen closed meanwhile).
    final messenger = ScaffoldMessenger.of(context);
    final previous = _favorite;
    setState(() => _favorite = !previous); // optimistic

    final result = await ref
        .read(favoriteRepositoryProvider)
        .toggleFavorite(widget.businessId);

    if (!mounted) return;
    result.when(
      success: (isFavorite) {
        setState(() => _favorite = isFavorite); // server truth
        // Every loaded favorites page refetches together.
        ref.read(favoritesVersionProvider.notifier).state++;
      },
      onFailure: (failure) {
        setState(() => _favorite = previous); // rollback
        messenger.showSnackBar(SnackBar(
          content: Text(failure.message),
          backgroundColor: AppColors.error,
        ));
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final heart = Icon(
      _favorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
      size: widget.size,
      color: _favorite
          ? AppColors.error
          : (widget.variant == FavoriteVariant.floating
              ? const Color(0xFF344054)
              : Theme.of(context).colorScheme.outline),
    );

    final child = widget.variant == FavoriteVariant.floating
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
      onPressed: () => AccessGuard.of(context, ref, action: _toggle),
      tooltip: _favorite ? 'إزالة من المفضلة' : 'أضف إلى المفضلة',
      padding: EdgeInsets.zero,
      constraints: widget.variant == FavoriteVariant.floating
          ? const BoxConstraints(minWidth: 36, minHeight: 36)
          : null,
      icon: child,
    );
  }
}
