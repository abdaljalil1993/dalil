import '../../../../core/error/result.dart';
import '../entities/business.dart';
import '../entities/paged_result.dart';

abstract class BusinessRepository {
  Future<Result<List<Business>>> getBusinessesByCategory({
    required int categoryId,
    int? subCategoryId,
    int? cityId,
    String? sort,
    bool openNow = false,
  });

  Future<Result<Business>> getBusinessBySlug(String slug);

  Future<Result<List<Business>>> searchBusinesses({
    required String query,
    int? categoryId,
    int? cityId,
    double? lat,
    double? lng,
    int? radius,
    String? sort,
    bool openNow = false,
  });

  Future<Result<List<Business>>> getFeaturedBusinesses(int cityId);

  /// One page of the approved browse list (`GET /businesses`) — the full
  /// version of a home section behind its «عرض الكل».
  /// [sort]: `relevance|rating|reviews|newest|distance|name|popular`.
  Future<Result<PagedResult<Business>>> browseBusinesses({
    String? sort,
    bool featuredOnly = false,
    int page = 1,
    int limit = 50,
  });

  /// Submit a new business for review (`POST /businesses`).
  /// `isOwner: true` links it to the submitter; `false` makes it a
  /// suggestion. Empty strings are normalized to null upstream.
  Future<Result<void>> createBusiness({
    required String name,
    required int categoryId,
    required int cityId,
    int? subCategoryId,
    String? nameEn,
    String? shortDescription,
    String? address,
    String? district,
    String? phone,
    String? whatsapp,
    String? website,
    String? email,
    int? priceRange,
    required bool isOwner,
  });

  /// Admin moderation list (`GET /businesses/admin/all`).
  /// `status`: `pending` | `approved` | `rejected` | `suspended` | `all`.
  Future<Result<PagedResult<Business>>> adminListBusinesses({
    required String status,
    int page = 1,
    int limit = 50,
  });

  /// Approve / reject / suspend (`PATCH /businesses/{id}/status`).
  Future<Result<void>> setBusinessStatus({
    required String id,
    required String status,
    String? adminNote,
  });
}
