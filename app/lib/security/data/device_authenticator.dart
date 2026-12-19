import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';
import 'package:local_auth_android/local_auth_android.dart';

/// Resultado de um pedido de biometria/PIN (R13.1).
enum AuthOutcome {
  success,

  /// Cancelado ou não reconhecido: o T00 continua, com "Desbloquear".
  failed,

  /// Tentativas demais: o aparelho pede para esperar.
  lockedOut,

  /// O aparelho não tem biometria nem bloqueio de tela configurados.
  unavailable,
}

/// Fronteira com o Android e o iOS: o prompt de biometria ou PIN do aparelho.
/// Os testes trocam por um falso.
abstract interface class DeviceAuthenticator {
  Future<AuthOutcome> authenticate();
}

/// BiometricPrompt no Android e Face ID no iOS, via `local_auth`, aceitando o
/// PIN do aparelho (R13.1).
class LocalDeviceAuthenticator implements DeviceAuthenticator {
  LocalDeviceAuthenticator({LocalAuthentication? auth})
    : _auth = auth ?? LocalAuthentication();

  final LocalAuthentication _auth;

  @override
  Future<AuthOutcome> authenticate() async {
    try {
      final ok = await _auth.authenticate(
        localizedReason: 'Confirme que é você para abrir o Vilanance',
        persistAcrossBackgrounding: true,
        authMessages: const [
          AndroidAuthMessages(
            signInTitle: 'Desbloquear o Vilanance',
            signInHint: 'Use a biometria ou o bloqueio de tela',
            cancelButton: 'Cancelar',
          ),
        ],
      );
      return ok ? AuthOutcome.success : AuthOutcome.failed;
    } on LocalAuthException catch (e) {
      return switch (e.code) {
        LocalAuthExceptionCode.noCredentialsSet => AuthOutcome.unavailable,
        LocalAuthExceptionCode.temporaryLockout ||
        LocalAuthExceptionCode.biometricLockout => AuthOutcome.lockedOut,
        _ => AuthOutcome.failed,
      };
    }
  }
}

final deviceAuthenticatorProvider = Provider<DeviceAuthenticator>(
  (ref) => LocalDeviceAuthenticator(),
);
