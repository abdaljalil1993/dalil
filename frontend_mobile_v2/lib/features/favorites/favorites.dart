/// Public surface of the `favorites` feature.
///
/// Other features (business cards, details, account) import through this
/// barrel — never reach into `features/favorites/**` internals
/// (CONVENTIONS_AR.md §2).
library;

export 'domain/repositories/favorite_repository.dart';
export 'providers/favorites_providers.dart';
export 'presentation/widgets/favorite_button.dart';
