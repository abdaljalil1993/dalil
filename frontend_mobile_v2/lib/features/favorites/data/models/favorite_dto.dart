import '../../../businesses/data/models/business_dto.dart';

/// One row of `GET /favorites`: `{ id, createdAt, business: {…} }`.
/// The business payload is a full serializer with `isFavorite: true`.
class FavoriteDto {
  const FavoriteDto({this.id, this.createdAt, this.business});

  /// Favorite row id (not the business id).
  final String? id;
  final String? createdAt;
  final BusinessDto? business;

  factory FavoriteDto.fromJson(Map<String, dynamic> json) => FavoriteDto(
        id: json['id']?.toString(),
        createdAt: json['createdAt'] as String?,
        business: json['business'] != null
            ? BusinessDto.fromJson(json['business'] as Map<String, dynamic>)
            : null,
      );
}
