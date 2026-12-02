import 'package:flutter/material.dart';

import '../utils/category_icons.dart';

/// A category's visual mark — Material glyph, or the raw emoji when the
/// backend stores one (same behavior as the web's `CategoryIcon`).
///
/// One place for the rule: known icon name → [Icon]; anything else that
/// reads as an emoji → [Text] tinted with the category color; otherwise
/// the shared fallback glyph. Never renders the raw name string.
class CategoryGlyph extends StatelessWidget {
  const CategoryGlyph({
    super.key,
    required this.name,
    required this.color,
    this.size = 26,
  });

  /// `category.icon` — `MedicalServices`, an emoji, or null.
  final String? name;

  /// Category color (already parsed from `#RRGGBB`).
  final Color color;

  final double size;

  @override
  Widget build(BuildContext context) {
    // Emoji only when it is NOT a known icon name — a name always wins.
    if (!hasCategoryIcon(name) && isCategoryEmoji(name)) {
      return Text(
        name!,
        textAlign: TextAlign.center,
        style: TextStyle(
          color: color,
          fontSize: size * 0.9,
          height: 1,
        ),
      );
    }
    return Icon(categoryIcon(name), color: color, size: size);
  }
}
