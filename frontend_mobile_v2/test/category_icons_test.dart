import 'package:dalilak_mobile/core/utils/category_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  /// The exact `icon` values the backend seeds (checked live against
  /// `GET /categories`) — these were all falling back to the generic
  /// glyph before the PascalCase fix.
  const seededFromApi = <String>{
    'MedicalServices',
    'LocalHospital',
    'LocalPharmacy',
    'Restaurant',
    'LocalCafe',
    'Hotel',
    'Gavel',
    'Attractions',
    'Handyman',
    'LocalShipping',
    'LocalGroceryStore',
    'Spa',
    'DirectionsCar',
    'School',
    'BusinessCenter',
    'ShoppingBag',
    'CleaningServices',
    'Celebration',
    'Pets',
    'AccountBalance',
  };

  group('categoryIcon', () {
    test('every icon the API serves maps to a distinct real glyph', () {
      for (final name in seededFromApi) {
        expect(
          categoryIcon(name),
          isNot(Icons.category_rounded),
          reason: '"$name" must not fall back to the generic icon',
        );
      }
      // 20 distinct names → 20 distinct icons (no accidental collapse).
      expect(seededFromApi.map(categoryIcon).toSet(), hasLength(20));
    });

    test('legacy snake_case keys still resolve', () {
      expect(categoryIcon('medical_services'), Icons.medical_services);
      expect(categoryIcon('local_grocery_store'), Icons.local_grocery_store);
      expect(categoryIcon('restaurant'), Icons.restaurant);
    });

    test('unknown or missing names fall back to the generic icon', () {
      expect(categoryIcon(null), Icons.category_rounded);
      expect(categoryIcon(''), Icons.category_rounded);
      expect(categoryIcon('NotARealIcon'), Icons.category_rounded);
    });
  });

  group('hasCategoryIcon', () {
    test('true for known keys, false for emoji/unknown/null', () {
      expect(hasCategoryIcon('MedicalServices'), isTrue);
      expect(hasCategoryIcon('medical_services'), isTrue);
      expect(hasCategoryIcon('🏥'), isFalse);
      expect(hasCategoryIcon('NotARealIcon'), isFalse);
      expect(hasCategoryIcon(null), isFalse);
    });
  });

  group('isCategoryEmoji', () {
    test('detects emoji values', () {
      expect(isCategoryEmoji('🏥'), isTrue);
      expect(isCategoryEmoji('🛒'), isTrue);
      expect(isCategoryEmoji('👨‍🍳'), isTrue); // ZWJ sequence
      expect(isCategoryEmoji('❤️'), isTrue); // variation selector
    });

    test('never mistakes names for emoji', () {
      expect(isCategoryEmoji('MedicalServices'), isFalse);
      expect(isCategoryEmoji('أطباء'), isFalse);
      expect(isCategoryEmoji(null), isFalse);
      expect(isCategoryEmoji(''), isFalse);
    });
  });

  group('parseHexColor', () {
    test('parses #RRGGBB with and without the hash', () {
      expect(parseHexColor('#EF4444'), const Color(0xFFEF4444));
      expect(parseHexColor('EF4444'), const Color(0xFFEF4444));
    });

    test('rejects non-hex and empty input', () {
      expect(parseHexColor('red'), isNull);
      expect(parseHexColor('#GGG'), isNull);
      expect(parseHexColor(''), isNull);
      expect(parseHexColor(null), isNull);
    });
  });
}
