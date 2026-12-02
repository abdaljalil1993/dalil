import '../../../../core/error/failures.dart';
import '../../../../core/error/result.dart';
import '../repositories/business_repository.dart';
import 'usecase.dart';

/// One moderation decision for one business.
class SetBusinessStatusParams {
  const SetBusinessStatusParams({
    required this.id,
    required this.status,
    this.adminNote,
  });

  /// Business UUID.
  final String id;

  /// `approved` | `rejected` | `suspended` (backend enum).
  final String status;

  /// Optional reason shown to the owner (`adminNote`, ≤ 2000 chars).
  final String? adminNote;
}

/// Approve / reject / suspend a business — an audited admin write, so it
/// goes through a UseCase (decision matrix §5).
///
/// The server stays the source of truth; this mirrors its hard rules
/// (allowed statuses, note length) for instant feedback, and its
/// `errors[]` still arrive through [Failure.fieldErrors].
class SetBusinessStatusUseCase
    extends UseCase<Result<void>, SetBusinessStatusParams> {
  const SetBusinessStatusUseCase(this._repository);

  final BusinessRepository _repository;

  static const allowed = {'approved', 'rejected', 'suspended'};

  @override
  Future<Result<void>> call(SetBusinessStatusParams params) async {
    final errors = <String, String>{};

    if (params.id.trim().isEmpty) errors['id'] = 'معرّف النشاط مفقود';
    if (!allowed.contains(params.status)) {
      errors['status'] = 'حالة غير مسموحة';
    }
    final note = params.adminNote?.trim() ?? '';
    if (note.length > 2000) {
      errors['adminNote'] = 'الملاحظة طويلة جداً (2000 حرف كحد أقصى)';
    }

    if (errors.isNotEmpty) {
      return FailureResult(Failure(
        message: 'تعذّر تنفيذ الإجراء',
        fieldErrors: errors,
      ));
    }

    return _repository.setBusinessStatus(
      id: params.id.trim(),
      status: params.status,
      adminNote: note.isEmpty ? null : note,
    );
  }
}
