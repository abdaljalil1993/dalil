import 'package:dalilak_mobile/core/error/result.dart';
import 'package:dalilak_mobile/features/businesses/domain/repositories/business_repository.dart';
import 'package:dalilak_mobile/features/businesses/domain/usecases/create_business_usecase.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockBusinessRepository extends Mock implements BusinessRepository {}

void main() {
  late _MockBusinessRepository repo;

  setUp(() => repo = _MockBusinessRepository());

  /// Stubs a successful submit — used to prove the valid path delegates.
  /// Every non-default arg the tests send must be a matcher here, or the
  /// stub misses the real call (mocktail fills omitted args with defaults).
  void stubSuccess() {
    when(() => repo.createBusiness(
          name: any(named: 'name'),
          categoryId: any(named: 'categoryId'),
          cityId: any(named: 'cityId'),
          website: any(named: 'website'),
          isOwner: any(named: 'isOwner'),
        )).thenAnswer((_) async => const Success<void>(null));
  }

  group('CreateBusinessUseCase', () {
    test('rejects a short name without touching the repository', () async {
      final result = await CreateBusinessUseCase(repo).call(
        const CreateBusinessParams(
          name: 'أ',
          categoryId: 1,
          cityId: 1,
        ),
      );

      expect(result.isFailure, isTrue);
      expect(result.failureOrNull?.fieldErrors['name'], isNotNull);
      verifyNever(() => repo.createBusiness(
            name: any(named: 'name'),
            categoryId: any(named: 'categoryId'),
            cityId: any(named: 'cityId'),
            isOwner: any(named: 'isOwner'),
          ));
    });

    test('rejects a missing category with a field error', () async {
      final result = await CreateBusinessUseCase(repo).call(
        const CreateBusinessParams(
          name: 'عيادة النور',
          categoryId: 0, // backend: min 1
          cityId: 1,
        ),
      );

      expect(result.isFailure, isTrue);
      expect(result.failureOrNull?.fieldErrors['categoryId'], isNotNull);
      verifyNever(() => repo.createBusiness(
            name: any(named: 'name'),
            categoryId: any(named: 'categoryId'),
            cityId: any(named: 'cityId'),
            isOwner: any(named: 'isOwner'),
          ));
    });

    test('rejects a malformed phone before the round-trip', () async {
      final result = await CreateBusinessUseCase(repo).call(
        const CreateBusinessParams(
          name: 'مكتب أبو قاسم للمحاماة',
          categoryId: 3,
          cityId: 1,
          phone: '12', // backend PHONE_RE needs ≥6 chars
        ),
      );

      expect(result.isFailure, isTrue);
      expect(result.failureOrNull?.fieldErrors['phone'], isNotNull);
      verifyNever(() => repo.createBusiness(
            name: any(named: 'name'),
            categoryId: any(named: 'categoryId'),
            cityId: any(named: 'cityId'),
            isOwner: any(named: 'isOwner'),
          ));
    });

    test('valid params delegate with trimmed values and isOwner', () async {
      stubSuccess();

      final result = await CreateBusinessUseCase(repo).call(
        const CreateBusinessParams(
          name: '  فندق الشام  ',
          categoryId: 5,
          cityId: 2,
          website: 'https://sham.example',
          isOwner: true,
        ),
      );

      expect(result.isSuccess, isTrue);
      verify(() => repo.createBusiness(
            name: 'فندق الشام', // trimmed
            categoryId: 5,
            cityId: 2,
            website: 'https://sham.example',
            isOwner: true,
          )).called(1);
    });

    test('an empty optional string is sent as null, not ""', () async {
      stubSuccess();

      await CreateBusinessUseCase(repo).call(
        const CreateBusinessParams(
          name: 'صيدلية الشفاء',
          categoryId: 7,
          cityId: 1,
          phone: '   ',
          email: '',
        ),
      );

      // The exact-match verify only passes if phone/email became null
      // (omitted named args in the matcher equal their null defaults).
      verify(() => repo.createBusiness(
            name: 'صيدلية الشفاء',
            categoryId: 7,
            cityId: 1,
            phone: null,
            email: null,
            isOwner: true,
          )).called(1);
    });
  });
}
