import 'package:flutter_test/flutter_test.dart';
import 'package:local_auth/local_auth.dart';
import 'package:local_auth_android/local_auth_android.dart';
import 'package:vilanance/security/data/device_authenticator.dart';

class _FakeLocalAuthentication extends LocalAuthentication {
  _FakeLocalAuthentication(this.answer);

  final Object answer;
  final reasons = <String>[];

  @override
  Future<bool> authenticate({
    required String localizedReason,
    Iterable<AuthMessages> authMessages = const [],
    bool biometricOnly = false,
    bool sensitiveTransaction = true,
    bool persistAcrossBackgrounding = false,
  }) async {
    reasons.add(localizedReason);
    final answer = this.answer;
    if (answer is LocalAuthException) throw answer;
    return answer as bool;
  }
}

const _exceptionOutcomes = <LocalAuthExceptionCode, AuthOutcome>{
  LocalAuthExceptionCode.authInProgress: AuthOutcome.failed,
  LocalAuthExceptionCode.uiUnavailable: AuthOutcome.failed,
  LocalAuthExceptionCode.userCanceled: AuthOutcome.failed,
  LocalAuthExceptionCode.timeout: AuthOutcome.failed,
  LocalAuthExceptionCode.systemCanceled: AuthOutcome.failed,
  LocalAuthExceptionCode.noCredentialsSet: AuthOutcome.unavailable,
  LocalAuthExceptionCode.noBiometricsEnrolled: AuthOutcome.failed,
  LocalAuthExceptionCode.noBiometricHardware: AuthOutcome.failed,
  LocalAuthExceptionCode.biometricHardwareTemporarilyUnavailable:
      AuthOutcome.failed,
  LocalAuthExceptionCode.temporaryLockout: AuthOutcome.lockedOut,
  LocalAuthExceptionCode.biometricLockout: AuthOutcome.lockedOut,
  LocalAuthExceptionCode.userRequestedFallback: AuthOutcome.failed,
  LocalAuthExceptionCode.deviceError: AuthOutcome.failed,
  LocalAuthExceptionCode.unknownError: AuthOutcome.failed,
};

void main() {
  final cases = <String, ({Object answer, AuthOutcome outcome})>{
    'true': (answer: true, outcome: AuthOutcome.success),
    'false': (answer: false, outcome: AuthOutcome.failed),
    for (final entry in _exceptionOutcomes.entries)
      entry.key.name: (
        answer: LocalAuthException(code: entry.key),
        outcome: entry.value,
      ),
  };

  test('R13.1 a tabela cobre todos os códigos do plugin', () {
    expect(
      _exceptionOutcomes.keys,
      unorderedEquals(LocalAuthExceptionCode.values),
    );
  });

  group('R13.1 o retorno do plugin vira o resultado do T00', () {
    cases.forEach((name, expected) {
      test('$name vira ${expected.outcome.name}', () async {
        final plugin = _FakeLocalAuthentication(expected.answer);
        final auth = LocalDeviceAuthenticator(auth: plugin);

        expect(await auth.authenticate(), expected.outcome);
        expect(plugin.reasons, ['Confirme que é você para abrir o Vilanance']);
      });
    });
  });
}
