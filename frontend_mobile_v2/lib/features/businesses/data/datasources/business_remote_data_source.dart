import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_envelope.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../models/business_dto.dart';

class BusinessRemoteDataSource {
  final ApiClient _api;

  BusinessRemoteDataSource(this._api);

  /// UI sort labels → API contract values (backend rejects unknown sorts
  /// with 422). Single translation point for every call site.
  static const _sortToApi = <String, String>{
    'recommended': 'relevance',
  };

  static String? _apiSort(String? sort) =>
      sort == null ? null : (_sortToApi[sort] ?? sort);

  Future<List<BusinessDto>> getBusinessesByCategory({
    required int categoryId,
    int? subCategoryId,
    int? cityId,
    String? sort,
    bool openNow = false,
  }) async {
    final queryParams = <String, dynamic>{
      'categoryId': categoryId,
      if (subCategoryId != null) 'subCategoryId': subCategoryId,
      if (cityId != null) 'cityId': cityId,
      if (_apiSort(sort) != null) 'sort': _apiSort(sort),
      if (openNow) 'openNow': 'true',
    };

    final result = await _api.get<List<dynamic>>(
      ApiEndpoints.businesses,
      query: queryParams,
    );

    return result.when(
      success: (data) => data
          .whereType<Map<String, dynamic>>()
          .map((json) => BusinessDto.fromJson(json))
          .toList(),
      onFailure: (failure) => throw failure, // keep the typed Failure
    );
  }

  Future<BusinessDto> getBusinessBySlug(String slug) async {
    final result = await _api.get<Map<String, dynamic>>(
      '/businesses/$slug',
    );

    return result.when(
      success: (data) => BusinessDto.fromJson(data),
      onFailure: (failure) => throw failure, // keep the typed Failure
    );
  }

  Future<List<BusinessDto>> searchBusinesses({
    required String query,
    int? categoryId,
    int? cityId,
    double? lat,
    double? lng,
    int? radius,
    String? sort,
    bool openNow = false,
  }) async {
    final queryParams = <String, dynamic>{
      'q': query,
      if (openNow) 'openNow': 'true',
      if (categoryId != null) 'categoryId': categoryId,
      if (cityId != null) 'cityId': cityId,
      if (lat != null) 'lat': lat,
      if (lng != null) 'lng': lng,
      if (radius != null) 'radius': radius,
      if (_apiSort(sort) != null) 'sort': _apiSort(sort),
    };

    final result = await _api.get<List<dynamic>>(
      ApiEndpoints.businessesSearch,
      query: queryParams,
    );

    return result.when(
      success: (data) => data
          .whereType<Map<String, dynamic>>()
          .map((json) => BusinessDto.fromJson(json))
          .toList(),
      onFailure: (failure) => throw failure, // keep the typed Failure
    );
  }

  Future<List<BusinessDto>> getFeaturedBusinesses(int cityId) async {
    final result = await _api.get<List<dynamic>>(
      ApiEndpoints.featured,
      query: {'cityId': cityId},
    );

    return result.when(
      success: (data) => data
          .whereType<Map<String, dynamic>>()
          .map((json) => BusinessDto.fromJson(json))
          .toList(),
      onFailure: (failure) => throw failure, // keep the typed Failure
    );
  }

  /// `GET /businesses` — one page of the approved browse list: the full
  /// version of a home section behind its «عرض الكل». [sort] passes
  /// through [_apiSort] like every other call site.
  Future<Paged<BusinessDto>> browseBusinesses({
    String? sort,
    bool featuredOnly = false,
    int page = 1,
    int limit = 50,
  }) async {
    final result = await _api.getPaged<BusinessDto>(
      ApiEndpoints.businesses,
      query: {
        if (_apiSort(sort) != null) 'sort': _apiSort(sort),
        if (featuredOnly) 'featured': 'true',
        'page': page,
        'limit': limit,
      },
      parse: (raw) => BusinessDto.fromJson(raw as Map<String, dynamic>),
    );

    return result.when(
      success: (paged) => paged,
      onFailure: (failure) => throw failure, // keep the typed Failure
    );
  }

  /// `POST /businesses` — submit for review. The server answers 422 with
  /// `errors[]`; the typed [Failure] (with `fieldErrors`) is rethrown so
  /// the form can bind each message to its field (handoff rule #4).
  Future<void> createBusiness({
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
  }) async {
    final body = <String, dynamic>{
      'name': name,
      'categoryId': categoryId,
      'cityId': cityId,
      'isOwner': isOwner,
      if (subCategoryId != null) 'subCategoryId': subCategoryId,
      if (nameEn != null) 'nameEn': nameEn,
      if (shortDescription != null) 'shortDescription': shortDescription,
      if (address != null) 'address': address,
      if (district != null) 'district': district,
      if (phone != null) 'phone': phone,
      if (whatsapp != null) 'whatsapp': whatsapp,
      if (website != null) 'website': website,
      if (email != null) 'email': email,
      if (priceRange != null) 'priceRange': priceRange,
    };

    final result = await _api.post<void>(ApiEndpoints.businesses, body: body);
    result.when(
      success: (_) {},
      onFailure: (failure) => throw failure, // keep the typed Failure
    );
  }

  /// `GET /businesses/admin/all` — moderation queue. Uses [getPaged] so
  /// `meta.total` / `meta.hasNext` survive (admin access is enforced
  /// server-side; a non-admin token gets 403 + typed Failure).
  Future<Paged<BusinessDto>> adminListBusinesses({
    required String status,
    int page = 1,
    int limit = 50,
  }) async {
    final result = await _api.getPaged<BusinessDto>(
      ApiEndpoints.businessesAdminAll,
      query: {'status': status, 'page': page, 'limit': limit},
      parse: (raw) => BusinessDto.fromJson(raw as Map<String, dynamic>),
    );

    return result.when(
      success: (paged) => paged,
      onFailure: (failure) => throw failure, // keep the typed Failure
    );
  }

  /// `PATCH /businesses/{id}/status` — the audited moderation write.
  Future<void> setBusinessStatus({
    required String id,
    required String status,
    String? adminNote,
  }) async {
    final result = await _api.patch<void>(
      ApiEndpoints.businessStatus(id),
      body: {
        'status': status,
        if (adminNote != null) 'adminNote': adminNote,
      },
    );

    result.when(
      success: (_) {},
      onFailure: (failure) => throw failure, // keep the typed Failure
    );
  }
}
