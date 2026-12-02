import 'package:dalilak_mobile/features/catalog/data/mappers/catalog_mappers.dart';
import 'package:dalilak_mobile/features/catalog/data/models/city_dto.dart';
import 'package:flutter_test/flutter_test.dart';

/// Mirrors a real `GET /cities` item (captured from the running backend)
/// so a backend shape change surfaces here instead of a blank picker row.
void main() {
  const realCity = {
    'id': 1,
    'name': 'دمشق',
    'nameEn': 'Damascus',
    'slug': 'damascus',
    'state': 'دمشق',
    'country': 'سوريا',
    'latitude': 33.5138,
    'longitude': 36.2765,
    'image': null,
    'isActive': true,
    'sortOrder': 0,
    'businessCount': 3,
  };

  test('parses a real /cities item: int id becomes the string key', () {
    final city = CityDto.fromJson(realCity).toEntity();

    // The picker matches `defaultCityIdProvider` (String) against City.id.
    expect(city.id, '1');
    expect(city.name, 'دمشق');
    expect(city.slug, 'damascus');
    expect(city.businessCount, 3);
    expect(city.localizedName('ar'), 'دمشق');
    expect(city.localizedName('en'), 'Damascus');
  });

  test('missing optional fields never crash the picker', () {
    final city = CityDto.fromJson(const {'id': 9, 'name': 'حلب'}).toEntity();

    expect(city.id, '9');
    expect(city.slug, ''); // defaults, not null crashes
    expect(city.businessCount, 0);
    // nameEn null → localized name falls back to `name`.
    expect(city.localizedName('en'), 'حلب');
  });
}
