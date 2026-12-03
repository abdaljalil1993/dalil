import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/di/providers.dart';
import '../domain/entities/business.dart';
import '../domain/entities/paged_result.dart';
import '../domain/repositories/business_repository.dart';
import '../domain/usecases/create_business_usecase.dart';
import '../domain/usecases/set_business_status_usecase.dart';
import '../data/datasources/business_remote_data_source.dart';
import '../data/repositories/business_repository_impl.dart';

// Data source provider
final businessRemoteDataSourceProvider = Provider<BusinessRemoteDataSource>((ref) {
  return BusinessRemoteDataSource(ref.watch(apiClientProvider));
});

// Repository provider
final businessRepositoryProvider = Provider<BusinessRepository>((ref) {
  return BusinessRepositoryImpl(ref.watch(businessRemoteDataSourceProvider));
});

// Sensitive write → UseCase (decision matrix §5)
final createBusinessUseCaseProvider = Provider<CreateBusinessUseCase>((ref) {
  return CreateBusinessUseCase(ref.watch(businessRepositoryProvider));
});

final setBusinessStatusUseCaseProvider = Provider<SetBusinessStatusUseCase>(
  (ref) => SetBusinessStatusUseCase(ref.watch(businessRepositoryProvider)),
);

/// Admin moderation list — one entry per status tab. `autoDispose` so a
/// closed review screen doesn't hold the payload; actions invalidate
/// their tab to refetch (event-driven, never during build).
final adminBusinessesProvider = FutureProvider.autoDispose
    .family<PagedResult<Business>, String>((ref, status) async {
  final result =
      await ref.watch(businessRepositoryProvider).adminListBusinesses(
            status: status,
          );
  return result.when(
    success: (paged) => paged,
    onFailure: (failure) => throw failure, // keeps the typed Failure
  );
});

// Businesses by category provider (with filters)
final businessesByCategoryProvider = FutureProvider.family<
    List<Business>,
    ({
      int categoryId,
      int? subCategoryId,
      int? cityId,
      bool openNow,
      String sortBy,
    })>((ref, params) async {
  final repo = ref.watch(businessRepositoryProvider);
  final result = await repo.getBusinessesByCategory(
    categoryId: params.categoryId,
    subCategoryId: params.subCategoryId,
    cityId: params.cityId,
    sort: params.sortBy,
    openNow: params.openNow,
  );

  return result.when(
    success: (businesses) => businesses,
    onFailure: (failure) => throw failure,
  );
});

// Business details provider (by slug)
final businessDetailsProvider =
    FutureProvider.family<Business, String>((ref, slug) async {
  final repo = ref.watch(businessRepositoryProvider);
  final result = await repo.getBusinessBySlug(slug);

  return result.when(
    success: (business) => business,
    onFailure: (failure) => throw failure,
  );
});

// Search businesses provider. autoDispose: a query is only alive while
// the search screen is showing it — keystrokes don't pile up in memory.
final searchBusinessesProvider = FutureProvider.autoDispose.family<
    List<Business>,
    ({
      String query,
      int? categoryId,
      int? cityId,
      double? lat,
      double? lng,
      int? radius,
      String? sort,
      bool openNow,
    })>((ref, params) async {
  final repo = ref.watch(businessRepositoryProvider);
  final result = await repo.searchBusinesses(
    query: params.query,
    categoryId: params.categoryId,
    cityId: params.cityId,
    lat: params.lat,
    lng: params.lng,
    radius: params.radius,
    sort: params.sort,
    openNow: params.openNow,
  );

  return result.when(
    success: (businesses) => businesses,
    onFailure: (failure) => throw failure,
  );
});

// Featured businesses provider
final featuredBusinessesProvider =
    FutureProvider.family<List<Business>, int>((ref, cityId) async {
  final repo = ref.watch(businessRepositoryProvider);
  final result = await repo.getFeaturedBusinesses(cityId);

  return result.when(
    success: (businesses) => businesses,
    onFailure: (failure) => throw failure,
  );
});

/// Args of one page of a «see all» browse list (home sections).
typedef BrowseQuery = ({String? sort, bool featuredOnly, int page});

/// One page of a home section's full list (`GET /businesses` with the
/// section's filter/sort). autoDispose: a closed list page releases its
/// payload; «المزيد» adds the next page as its own family entry.
final browseBusinessesProvider = FutureProvider.autoDispose
    .family<PagedResult<Business>, BrowseQuery>((ref, query) async {
  final result = await ref.watch(businessRepositoryProvider).browseBusinesses(
        sort: query.sort,
        featuredOnly: query.featuredOnly,
        page: query.page,
      );

  return result.when(
    success: (paged) => paged,
    onFailure: (failure) => throw failure, // keeps the typed Failure
  );
});
