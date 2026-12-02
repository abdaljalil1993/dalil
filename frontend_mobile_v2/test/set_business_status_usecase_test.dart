import 'package:dalilak_mobile/core/error/result.dart';
import 'package:dalilak_mobile/features/businesses/domain/repositories/business_repository.dart';
import 'package:dalilak_mobile/features/businesses/domain/usecases/set_business_status_usecase.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockBusinessRepository extends Mock implements BusinessRepository {}

void main() {
  late _MockBusinessRepository repo;

  setUp(() => repo = _MockBusinessRepository());

  /// Stubs a successful moderation write — every non-default arg the
  /// tests send must be a matcher, or the stub misses the real call
  /// (mocktail fills omitted args with their defaults).
  void stubSuccess() {
    when(() => repo.setBusinessStatus(
          id: any(named: 'id'),
          status: any(named: 'status'),
          adminNote: any(named: 'adminNote'),
        )).thenAnswer((_) async => const Success<void>(null));
  }

  group('SetBusinessStatusUseCase', () {
    test('rejects a status outside the backend enum, no round-trip',
        () async {
      final result = await SetBusinessStatusUseCase(repo).call(
        const SetBusinessStatusParams(
          id: '0db7a3b3-05e5-49d2-8ecc-19dba5410481',
          status: 'published', // not in approved|rejected|suspended
        ),
      );

      expect(result.isFailure, isTrue);
      expect(result.failureOrNull?.fieldErrors['status'], isNotNull);
      verifyNever(() => repo.setBusinessStatus(
            id: any(named: 'id'),
            status: any(named: 'status'),
            adminNote: any(named: 'adminNote'),
          ));
    });

    test('rejects a missing business id', () async {
      final result = await SetBusinessStatusUseCase(repo).call(
        const SetBusinessStatusParams(id: '  ', status: 'approved'),
      );

      expect(result.isFailure, isTrue);
      expect(result.failureOrNull?.fieldErrors['id'], isNotNull);
      verifyNever(() => repo.setBusinessStatus(
            id: any(named: 'id'),
            status: any(named: 'status'),
            adminNote: any(named: 'adminNote'),
          ));
    });

    test('rejects an over-long admin note before the round-trip', () async {
      final result = await SetBusinessStatusUseCase(repo).call(
        SetBusinessStatusParams(
          id: '0db7a3b3-05e5-49d2-8ecc-19dba5410481',
          status: 'rejected',
          adminNote: 'س' * 2001, // backend cap: 2000
        ),
      );

      expect(result.isFailure, isTrue);
      expect(result.failureOrNull?.fieldErrors['adminNote'], isNotNull);
      verifyNever(() => repo.setBusinessStatus(
            id: any(named: 'id'),
            status: any(named: 'status'),
            adminNote: any(named: 'adminNote'),
          ));
    });

    test('a valid approval delegates with a trimmed id and no note',
        () async {
      stubSuccess();

      final result = await SetBusinessStatusUseCase(repo).call(
        const SetBusinessStatusParams(
          id: '  0db7a3b3-05e5-49d2-8ecc-19dba5410481  ',
          status: 'approved',
        ),
      );

      expect(result.isSuccess, isTrue);
      verify(() => repo.setBusinessStatus(
            id: '0db7a3b3-05e5-49d2-8ecc-19dba5410481',
            status: 'approved',
            adminNote: null,
          )).called(1);
    });

    test('a rejection carries its trimmed reason', () async {
      stubSuccess();

      final result = await SetBusinessStatusUseCase(repo).call(
        const SetBusinessStatusParams(
          id: '0db7a3b3-05e5-49d2-8ecc-19dba5410481',
          status: 'rejected',
          adminNote: '  بيانات ناقصة  ',
        ),
      );

      expect(result.isSuccess, isTrue);
      verify(() => repo.setBusinessStatus(
            id: '0db7a3b3-05e5-49d2-8ecc-19dba5410481',
            status: 'rejected',
            adminNote: 'بيانات ناقصة',
          )).called(1);
    });

    test('an empty reason is sent as null, not an empty string', () async {
      stubSuccess();

      await SetBusinessStatusUseCase(repo).call(
        const SetBusinessStatusParams(
          id: '0db7a3b3-05e5-49d2-8ecc-19dba5410481',
          status: 'rejected',
          adminNote: '   ',
        ),
      );

      verify(() => repo.setBusinessStatus(
            id: '0db7a3b3-05e5-49d2-8ecc-19dba5410481',
            status: 'rejected',
            adminNote: null,
          )).called(1);
    });
  });
}
