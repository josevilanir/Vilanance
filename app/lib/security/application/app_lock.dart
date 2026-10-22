import 'package:drift/drift.dart' show Value;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../database/app_database.dart';
import '../../database/database_provider.dart';
import '../../settings/application/settings_providers.dart';
import '../data/device_authenticator.dart';

/// Sessão do T00: desbloqueada nesta abertura, pedindo biometria agora, ou
/// barrada por tentativas demais.
@immutable
class AppLockState {
  const AppLockState({
    this.unlocked = false,
    this.authenticating = false,
    this.lockedOut = false,
  });

  final bool unlocked;
  final bool authenticating;
  final bool lockedOut;
}

/// R13.2: passou do tempo configurado em segundo plano.
bool shouldRelock({
  required DateTime hiddenAt,
  required DateTime now,
  required int lockAfterSeconds,
}) => now.difference(hiddenAt) >= Duration(seconds: lockAfterSeconds);

class AppLockController extends Notifier<AppLockState> {
  DateTime? _hiddenAt;

  @override
  AppLockState build() => const AppLockState();

  DateTime _now() => ref.read(clockProvider)();

  /// O app saiu da tela. O prompt de PIN do aparelho também tira o app da
  /// tela; esse não conta.
  void hidden() {
    if (state.authenticating) return;
    _hiddenAt = _now();
  }

  /// O app voltou: rebloqueia se ficou fora mais que o configurado (R13.2).
  void shown() {
    final hiddenAt = _hiddenAt;
    _hiddenAt = null;
    final settings = ref.read(settingsProvider).value;
    if (hiddenAt == null || settings == null || !state.unlocked) return;
    if (shouldRelock(
      hiddenAt: hiddenAt,
      now: _now(),
      lockAfterSeconds: settings.lockAfterSeconds,
    )) {
      state = const AppLockState();
    }
  }

  /// Abre o prompt de biometria/PIN (R13.1). Sem bloqueio de tela no aparelho
  /// não há como confirmar a pessoa; quem tem o aparelho em mãos já tem acesso
  /// a ele, então o app abre.
  Future<void> unlock() async {
    if (state.authenticating || state.unlocked) return;
    state = const AppLockState(authenticating: true);
    final outcome = await ref.read(deviceAuthenticatorProvider).authenticate();
    state = switch (outcome) {
      AuthOutcome.success ||
      AuthOutcome.unavailable => const AppLockState(unlocked: true),
      AuthOutcome.lockedOut => const AppLockState(lockedOut: true),
      AuthOutcome.failed => const AppLockState(),
    };
  }

  /// Ligar a biometria (T01, T07): só liga se o aparelho autenticar agora. A
  /// sessão fica desbloqueada, para o T00 não cobrir a tela na hora.
  Future<AuthOutcome> confirmIdentity() async {
    if (state.authenticating) return AuthOutcome.failed;
    final unlocked = state.unlocked;
    state = AppLockState(unlocked: unlocked, authenticating: true);
    final outcome = await ref.read(deviceAuthenticatorProvider).authenticate();
    state = AppLockState(unlocked: unlocked || outcome == AuthOutcome.success);
    return outcome;
  }

  /// T07 Segurança: ligar só depois de o aparelho autenticar; desligar direto
  /// (quem está aqui já passou pelo T00).
  Future<AuthOutcome> setBiometrics({required bool enabled}) async {
    final outcome = enabled ? await confirmIdentity() : AuthOutcome.success;
    if (outcome == AuthOutcome.success) {
      await ref
          .read(settingsRepositoryProvider)
          .update(AppSettingsCompanion(biometricsEnabled: Value(enabled)));
    }
    return outcome;
  }
}

final appLockProvider = NotifierProvider<AppLockController, AppLockState>(
  AppLockController.new,
);

/// O T00 cobre o app? Nulo enquanto as configurações carregam: nada aparece
/// até saber.
final appLockedProvider = Provider<bool?>((ref) {
  final settings = ref.watch(settingsProvider).value;
  if (settings == null) return null;
  if (!settings.biometricsEnabled) return false;
  return !ref.watch(appLockProvider).unlocked;
});
