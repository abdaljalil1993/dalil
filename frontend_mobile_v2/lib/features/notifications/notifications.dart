/// Public surface of the `notifications` feature.
///
/// Other features (drawer, home app bar, account) import through this
/// barrel — never reach into `features/notifications/**` internals
/// (CONVENTIONS_AR.md §2).
library;

export 'domain/entities/app_notification.dart';
export 'domain/repositories/notification_repository.dart';
export 'providers/notifications_providers.dart';
export 'presentation/pages/notifications_screen.dart';
export 'presentation/widgets/notifications_bell.dart';
