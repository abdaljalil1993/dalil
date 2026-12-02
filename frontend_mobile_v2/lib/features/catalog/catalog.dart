/// Public surface of the `catalog` feature — other features (and the
/// navigation drawer) import ONLY this, never the internals
/// (CONVENTIONS_AR.md §2).
library;

export 'domain/entities/category.dart';
export 'domain/entities/city.dart';
export 'providers/catalog_providers.dart';
export 'providers/category_providers.dart';
export 'presentation/widgets/city_picker_sheet.dart';
