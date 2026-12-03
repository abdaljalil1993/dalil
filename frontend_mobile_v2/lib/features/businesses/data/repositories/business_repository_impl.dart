import '../../../../core/error/failures.dart';
import '../../../../core/error/result.dart';
import '../../domain/entities/business.dart';
import '../../domain/entities/paged_result.dart';
import '../../domain/repositories/business_repository.dart';
import '../datasources/business_remote_data_source.dart';
import '../mappers/business_mappers.dart';

class BusinessRepositoryImpl implements BusinessRepository {
  final BusinessRemoteDataSource _remoteDataSource;

  BusinessRepositoryImpl(this._remoteDataSource);

  @override
  Future<Result<List<Business>>> getBusinessesByCategory({
    required int categoryId,
    int? subCategoryId,
    int? cityId,
    String? sort,
    bool openNow = false,
  }) async {
    try {
      final dtos = await _remoteDataSource.getBusinessesByCategory(
        categoryId: categoryId,
        subCategoryId: subCategoryId,
        cityId: cityId,
        sort: sort,
        openNow: openNow,
      );
      return Success(dtos.map((dto) => dto.toEntity()).toList());
    } on Failure catch (f) {
      return FailureResult(f);
    } catch (e) {
      return FailureResult(Failure(message: e.toString()));
    }
  }

  @override
  Future<Result<Business>> getBusinessBySlug(String slug) async {
    try {
      final dto = await _remoteDataSource.getBusinessBySlug(slug);
      return Success(dto.toEntity());
    } on Failure catch (f) {
      return FailureResult(f);
    } catch (e) {
      return FailureResult(Failure(message: e.toString()));
    }
  }

  @override
  Future<Result<List<Business>>> searchBusinesses({
    required String query,
    int? categoryId,
    int? cityId,
    double? lat,
    double? lng,
    int? radius,
    String? sort,
    bool openNow = false,
  }) async {
    try {
      final dtos = await _remoteDataSource.searchBusinesses(
        query: query,
        categoryId: categoryId,
        cityId: cityId,
        lat: lat,
        lng: lng,
        radius: radius,
        sort: sort,
        openNow: openNow,
      );
      return Success(dtos.map((dto) => dto.toEntity()).toList());
    } on Failure catch (f) {
      return FailureResult(f);
    } catch (e) {
      return FailureResult(Failure(message: e.toString()));
    }
  }

  @override
  Future<Result<List<Business>>> getFeaturedBusinesses(int cityId) async {
    try {
      final dtos = await _remoteDataSource.getFeaturedBusinesses(cityId);
      return Success(dtos.map((dto) => dto.toEntity()).toList());
    } on Failure catch (f) {
      return FailureResult(f);
    } catch (e) {
      return FailureResult(Failure(message: e.toString()));
    }
  }

  @override
  Future<Result<PagedResult<Business>>> browseBusinesses({
    String? sort,
    bool featuredOnly = false,
    int page = 1,
    int limit = 50,
  }) async {
    try {
      final paged = await _remoteDataSource.browseBusinesses(
        sort: sort,
        featuredOnly: featuredOnly,
        page: page,
        limit: limit,
      );
      return Success(PagedResult(
        items: paged.items.map((dto) => dto.toEntity()).toList(),
        total: paged.total,
        hasNext: paged.hasNext,
      ));
    } on Failure catch (f) {
      return FailureResult(f);
    } catch (e) {
      return FailureResult(Failure(message: e.toString()));
    }
  }

  @override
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
  }) async {
    try {
      await _remoteDataSource.createBusiness(
        name: name,
        categoryId: categoryId,
        cityId: cityId,
        subCategoryId: subCategoryId,
        nameEn: nameEn,
        shortDescription: shortDescription,
        address: address,
        district: district,
        phone: phone,
        whatsapp: whatsapp,
        website: website,
        email: email,
        priceRange: priceRange,
        isOwner: isOwner,
      );
      return const Success(null);
    } on Failure catch (f) {
      return FailureResult(f);
    } catch (e) {
      return FailureResult(Failure(message: e.toString()));
    }
  }

  @override
  Future<Result<PagedResult<Business>>> adminListBusinesses({
    required String status,
    int page = 1,
    int limit = 50,
  }) async {
    try {
      final paged = await _remoteDataSource.adminListBusinesses(
        status: status,
        page: page,
        limit: limit,
      );
      return Success(PagedResult(
        items: paged.items.map((dto) => dto.toEntity()).toList(),
        total: paged.total,
        hasNext: paged.hasNext,
      ));
    } on Failure catch (f) {
      return FailureResult(f);
    } catch (e) {
      return FailureResult(Failure(message: e.toString()));
    }
  }

  @override
  Future<Result<void>> setBusinessStatus({
    required String id,
    required String status,
    String? adminNote,
  }) async {
    try {
      await _remoteDataSource.setBusinessStatus(
        id: id,
        status: status,
        adminNote: adminNote,
      );
      return const Success(null);
    } on Failure catch (f) {
      return FailureResult(f);
    } catch (e) {
      return FailureResult(Failure(message: e.toString()));
    }
  }
}
