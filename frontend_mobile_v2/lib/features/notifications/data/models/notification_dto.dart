import '../../domain/entities/app_notification.dart';

/// One row of `GET /notifications`.
///
/// The server sends `id` as a number and `createdAt` as an ISO string;
/// the domain carries the id as a string (same convention as Business)
/// and a parsed local DateTime.
class NotificationDto {
  const NotificationDto({
    this.id,
    this.type,
    this.title,
    this.body,
    this.isRead,
    this.data,
    this.createdAt,
  });

  final String? id;
  final String? type;
  final String? title;
  final String? body;
  final bool? isRead;
  final Map<String, dynamic>? data;
  final String? createdAt;

  factory NotificationDto.fromJson(Map<String, dynamic> json) => NotificationDto(
        id: json['id']?.toString(),
        type: json['type'] as String?,
        title: json['title'] as String?,
        body: json['body'] as String?,
        isRead: json['isRead'] as bool?,
        // `data` is a JSON column — an object when present, null otherwise.
        data: json['data'] is Map
            ? Map<String, dynamic>.from(json['data'] as Map)
            : null,
        createdAt: json['createdAt'] as String?,
      );

  AppNotification toEntity() => AppNotification(
        id: id ?? '',
        // A missing type would break the icon switch — `system` is the
        // backend's own default value.
        type: type ?? 'system',
        title: title ?? '',
        body: body,
        isRead: isRead ?? false,
        data: data,
        createdAt: (createdAt != null ? DateTime.tryParse(createdAt!) : null)
                ?.toLocal() ??
            DateTime.now(),
      );
}
