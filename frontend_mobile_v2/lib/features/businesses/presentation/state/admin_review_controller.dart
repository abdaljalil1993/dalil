import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/usecases/set_business_status_usecase.dart';
import '../../providers/business_providers.dart';

/// Explicit states for one moderation decision (conventions §6).
sealed class AdminReviewState {
  const AdminReviewState();
}

class AdminReviewIdle extends AdminReviewState {
  const AdminReviewIdle();
}

/// The business [id] currently being decided — the card spins its button.
class AdminReviewLoading extends AdminReviewState {
  const AdminReviewLoading(this.id);
  final String id;
}

class AdminReviewError extends AdminReviewState {
  const AdminReviewError(this.message);
  final String message;
}

/// Runs approve/reject through [SetBusinessStatusUseCase]. Success keeps
/// the card's tab fresh — the *screen* invalidates the providers (never
/// inside a build); this controller only owns the decision itself.
class AdminReviewController extends Notifier<AdminReviewState> {
  @override
  AdminReviewState build() => const AdminReviewIdle();

  /// Returns `true` on success so the caller can refresh its list.
  Future<bool> decide({
    required String id,
    required String status,
    String? adminNote,
  }) async {
    state = AdminReviewLoading(id);
    final result =
        await ref.read(setBusinessStatusUseCaseProvider).call(
              SetBusinessStatusParams(
                id: id,
                status: status,
                adminNote: adminNote,
              ),
            );
    return result.when(
      success: (_) {
        state = const AdminReviewIdle();
        return true;
      },
      onFailure: (failure) {
        state = AdminReviewError(failure.message);
        return false;
      },
    );
  }
}

final adminReviewControllerProvider =
    NotifierProvider<AdminReviewController, AdminReviewState>(
        AdminReviewController.new);
