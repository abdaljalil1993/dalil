import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/usecases/create_business_usecase.dart';
import '../../providers/business_providers.dart';

/// Explicit screen states for the add-business form (conventions §6).
sealed class AddBusinessState {
  const AddBusinessState();
}

class AddBusinessInitial extends AddBusinessState {
  const AddBusinessInitial();
}

class AddBusinessLoading extends AddBusinessState {
  const AddBusinessLoading();
}

class AddBusinessSuccess extends AddBusinessState {
  const AddBusinessSuccess();
}

class AddBusinessError extends AddBusinessState {
  const AddBusinessError(this.message, {this.fieldErrors = const {}});
  final String message;

  /// `{ field: message }` from the API `errors[]` — bound to the fields.
  final Map<String, String> fieldErrors;
}

/// Coordinates the UseCase ↔ the form. No business logic here — the
/// validation lives in `CreateBusinessUseCase`.
class AddBusinessController extends Notifier<AddBusinessState> {
  @override
  AddBusinessState build() => const AddBusinessInitial();

  Future<void> submit(CreateBusinessParams params) async {
    state = const AddBusinessLoading();
    final result =
        await ref.read(createBusinessUseCaseProvider).call(params);
    result.when(
      success: (_) => state = const AddBusinessSuccess(),
      onFailure: (failure) => state = AddBusinessError(
        failure.message,
        fieldErrors: failure.fieldErrors,
      ),
    );
  }

  void reset() => state = const AddBusinessInitial();
}

final addBusinessControllerProvider =
    NotifierProvider<AddBusinessController, AddBusinessState>(
        AddBusinessController.new);
