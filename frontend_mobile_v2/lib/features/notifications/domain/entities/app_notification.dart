/// One row of the member's notifications (`GET /notifications`).
class AppNotification {
  const AppNotification({
    required this.id,
    required this.type,
    required this.title,
    this.body,
    this.isRead = false,
    this.data,
    required this.createdAt,
  });

  /// Server id — numeric upstream, carried as a string everywhere
  /// (same convention as `Business.id`).
  final String id;

  /// Raw `NotificationType` value (`business_approved`, `new_review`, …).
  /// The presentation maps it onto an icon/colour.
  final String type;

  final String title;
  final String? body;
  final bool isRead;

  /// Free-form payload the backend attaches — usually
  /// `{ businessId, slug }` or `{ listingSlug }`.
  final Map<String, dynamic>? data;

  final DateTime createdAt;

  /// Deep-link target: the business slug this notification points at,
  /// when the server attached one. Tapping the card follows it.
  String? get businessSlug {
    final slug = data?['slug'];
    return slug is String && slug.isNotEmpty ? slug : null;
  }
}
