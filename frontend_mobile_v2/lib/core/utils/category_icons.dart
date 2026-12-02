import 'package:flutter/material.dart';

/// Maps the API's `category.icon` name to [IconData].
///
/// The backend stores **PascalCase** Material names (`MedicalServices`,
/// `LocalGroceryStore`) — the exact spellings the web's `CATEGORY_ICONS`
/// uses — so those keys come first. The old snake_case spellings are kept
/// as aliases so legacy rows (or older seeds) still resolve.
///
/// Unknown/null → [Icons.category_rounded], matching the web's fallback.
const Map<String, IconData> _icons = <String, IconData>{
  // ── PascalCase — what the backend actually serves (web parity) ──
  'MedicalServices': Icons.medical_services,
  'LocalHospital': Icons.local_hospital,
  'LocalPharmacy': Icons.local_pharmacy,
  'Restaurant': Icons.restaurant,
  'LocalCafe': Icons.local_cafe,
  'Hotel': Icons.hotel,
  'Gavel': Icons.gavel,
  'Attractions': Icons.attractions,
  'Handyman': Icons.handyman,
  'LocalShipping': Icons.local_shipping,
  'LocalGroceryStore': Icons.local_grocery_store,
  'Spa': Icons.spa,
  'DirectionsCar': Icons.directions_car,
  'School': Icons.school,
  'BusinessCenter': Icons.business_center,
  'ShoppingBag': Icons.shopping_bag,
  'AccountBalance': Icons.account_balance,
  'Pets': Icons.pets,
  'FitnessCenter': Icons.fitness_center,
  'Storefront': Icons.storefront,
  'Construction': Icons.construction,
  'Bolt': Icons.bolt,
  'Plumbing': Icons.plumbing,
  'Celebration': Icons.celebration,
  'Church': Icons.church,
  'Mosque': Icons.mosque,
  'Computer': Icons.computer,
  'PhoneIphone': Icons.phone_iphone,
  'Checkroom': Icons.checkroom,
  'Chair': Icons.chair,
  'Category': Icons.category,
  'CleaningServices': Icons.cleaning_services,
  'HomeWork': Icons.home_work,
  'Work': Icons.work,

  // ── snake_case — legacy aliases (pre-fix rows / older seeds) ──
  'medical_services': Icons.medical_services,
  'restaurant': Icons.restaurant,
  'hotel': Icons.hotel,
  'gavel': Icons.gavel,
  'build': Icons.build,
  'local_shipping': Icons.local_shipping,
  'local_grocery_store': Icons.local_grocery_store,
  'cleaning_services': Icons.cleaning_services,
  'celebration': Icons.celebration,
  'shopping_cart': Icons.shopping_cart,
  'fitness_center': Icons.fitness_center,
  'school': Icons.school,
  'car_repair': Icons.car_repair,
  'home_repair_service': Icons.home_repair_service,
  'local_laundry_service': Icons.local_laundry_service,
  'spa': Icons.spa,
  'pets': Icons.pets,
  'storefront': Icons.storefront,
  'attractions': Icons.attractions,
  'local_pharmacy': Icons.local_pharmacy,
  'inventory_2': Icons.inventory_2_outlined,
  'apartment': Icons.apartment,
  'directions_car': Icons.directions_car,
  'work': Icons.work_outline,
  'account_balance': Icons.account_balance_outlined,
  'electric_bolt': Icons.electric_bolt_rounded,
  'plumbing': Icons.plumbing,
  'agriculture': Icons.agriculture,
  'local_cafe': Icons.local_cafe,
  'checkroom': Icons.checkroom,
  'photo_camera': Icons.photo_camera_outlined,
  'security': Icons.security_outlined,
};

/// The icon for [name], or [Icons.category_rounded] when unknown/null.
IconData categoryIcon(String? name) =>
    (name == null) ? Icons.category_rounded : (_icons[name] ?? Icons.category_rounded);

/// Whether [name] is a known icon key (i.e. it should render as a glyph,
/// never as text — an emoji value is the only thing we render as text).
bool hasCategoryIcon(String? name) => name != null && _icons.containsKey(name);

/// Whether [value] should be rendered as an emoji instead of a glyph —
/// the web's Extended-Pictographic check, approximated: any rune in the
/// emoji planes/blocks. Names (`MedicalServices`, `أطباء`) never match:
/// their runes all sit below U+2000.
bool isCategoryEmoji(String? value) {
  if (value == null || value.isEmpty) return false;
  return value.runes.any((r) =>
      (r >= 0x1F000 && r <= 0x1FAFF) || // emoticons, transport, symbols
      (r >= 0x1F1E6 && r <= 0x1F1FF) || // regional indicators (flags)
      (r >= 0x2600 && r <= 0x27BF) || // misc symbols + dingbats
      (r >= 0x2B00 && r <= 0x2BFF) || // misc symbols and arrows
      (r >= 0xFE00 && r <= 0xFE0F)); // variation selectors (❤️)
}

/// Parses `#RRGGBB` (with or without `#`); returns null when invalid.
Color? parseHexColor(String? value) {
  if (value == null || value.isEmpty) return null;
  try {
    final hex = value.replaceAll('#', '');
    if (hex.length == 6) return Color(int.parse('FF$hex', radix: 16));
    if (hex.length == 8) return Color(int.parse(hex, radix: 16));
  } catch (_) {}
  return null;
}
