import 'dart:async';

import 'package:vilanance/security/data/device_authenticator.dart';

/// O prompt de biometria/PIN do Android, no teste.
class FakeAuthenticator implements DeviceAuthenticator {
  /// O que o próximo prompt responde. Com [hold], fica aberto até [answer].
  AuthOutcome next = AuthOutcome.success;
  bool hold = false;
  int prompts = 0;
  Completer<AuthOutcome>? _open;

  bool get isOpen => _open != null;

  void answer(AuthOutcome outcome) {
    final open = _open!;
    _open = null;
    open.complete(outcome);
  }

  @override
  Future<AuthOutcome> authenticate() {
    prompts++;
    if (!hold) return Future.value(next);
    return (_open = Completer<AuthOutcome>()).future;
  }
}
