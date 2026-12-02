import '../../../../core/error/failures.dart';
import '../../../../core/error/result.dart';
import '../repositories/business_repository.dart';
import 'usecase.dart';

/// Everything `POST /businesses` needs. The three required fields are
/// non-nullable; the rest mirror the backend's optional body fields.
class CreateBusinessParams {
  const CreateBusinessParams({
    required this.name,
    required this.categoryId,
    required this.cityId,
    this.subCategoryId,
    this.nameEn,
    this.shortDescription,
    this.address,
    this.district,
    this.phone,
    this.whatsapp,
    this.website,
    this.email,
    this.priceRange,
    this.isOwner = true,
  });

  final String name;
  final int categoryId;
  final int cityId;
  final int? subCategoryId;
  final String? nameEn;
  final String? shortDescription;
  final String? address;
  final String? district;
  final String? phone;
  final String? whatsapp;
  final String? website;
  final String? email;

  /// `1..4` — rendered as `$`…`$$$$` like the web product.
  final int? priceRange;

  /// `true` → the business is linked to the submitter (`ownerId` set):
  /// later stages can edit it and upload photos. `false` → suggestion.
  final bool isOwner;
}

/// Submit a business for admin review — a write op, so it goes through
/// a UseCase (decision matrix §5).
///
/// The client mirrors the server's hard rules for instant feedback;
/// the server stays the source of truth and its `errors[]` come back
/// through [Failure.fieldErrors] (handoff rule #4).
class CreateBusinessUseCase
    extends UseCase<Result<void>, CreateBusinessParams> {
  const CreateBusinessUseCase(this._repository);

  final BusinessRepository _repository;

  /// Same shape as the backend's `PHONE_RE` (`common.ts`).
  static final _phone = RegExp(r'^[+0-9][0-9\s()-]{5,19}$');

  @override
  Future<Result<void>> call(CreateBusinessParams params) async {
    final errors = <String, String>{};

    if (params.name.trim().length < 2) {
      errors['name'] = 'الاسم قصير جداً (حرفان فأكثر)';
    }
    if (params.categoryId < 1) errors['categoryId'] = 'اختر التصنيف';
    if (params.cityId < 1) errors['cityId'] = 'اختر المدينة';

    final phone = params.phone?.trim() ?? '';
    if (phone.isNotEmpty && !_phone.hasMatch(phone)) {
      errors['phone'] = 'رقم هاتف غير صالح';
    }
    final whatsapp = params.whatsapp?.trim() ?? '';
    if (whatsapp.isNotEmpty && !_phone.hasMatch(whatsapp)) {
      errors['whatsapp'] = 'رقم واتساب غير صالح';
    }
    final website = params.website?.trim() ?? '';
    if (website.isNotEmpty && !_looksLikeUrl(website)) {
      errors['website'] = 'رابط غير صالح (مثال: https://example.com)';
    }
    final email = params.email?.trim() ?? '';
    if (email.isNotEmpty && !email.contains('@')) {
      errors['email'] = 'بريد إلكتروني غير صالح';
    }

    if (errors.isNotEmpty) {
      return FailureResult(Failure(
        message: 'راجع الحقول المميزة',
        fieldErrors: errors,
      ));
    }

    return _repository.createBusiness(
      name: params.name.trim(),
      categoryId: params.categoryId,
      cityId: params.cityId,
      subCategoryId: params.subCategoryId,
      nameEn: _emptyToNull(params.nameEn),
      shortDescription: _emptyToNull(params.shortDescription),
      address: _emptyToNull(params.address),
      district: _emptyToNull(params.district),
      phone: _emptyToNull(params.phone),
      whatsapp: _emptyToNull(params.whatsapp),
      website: _emptyToNull(params.website),
      email: _emptyToNull(params.email),
      priceRange: params.priceRange,
      isOwner: params.isOwner,
    );
  }

  static String? _emptyToNull(String? value) {
    final trimmed = value?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }

  static bool _looksLikeUrl(String value) {
    final uri = Uri.tryParse(value);
    return uri != null && uri.hasScheme && uri.host.contains('.');
  }
}
