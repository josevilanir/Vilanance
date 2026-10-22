import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../database/app_database.dart';
import '../../security/application/app_lock.dart';
import '../../security/data/device_authenticator.dart';
import '../../theme/choice_sheet.dart';
import '../../theme/components.dart';
import '../application/settings_service.dart';

String lockAfterLabel(int seconds) => switch (seconds) {
  0 => 'Imediatamente',
  < 60 => '$seconds segundos',
  60 => '1 minuto',
  _ => '${seconds ~/ 60} minutos',
};

/// T07 Segurança: biometria ao abrir (R13.1) e tempo para rebloquear (R13.2).
class SecuritySection extends ConsumerWidget {
  const SecuritySection({required this.settings, super.key});

  final SettingsRow settings;

  Future<void> _toggle(BuildContext context, WidgetRef ref, bool on) async {
    final messenger = ScaffoldMessenger.of(context);
    final outcome = await ref
        .read(appLockProvider.notifier)
        .setBiometrics(enabled: on);
    final problem = switch (outcome) {
      AuthOutcome.unavailable =>
        'Configure um bloqueio de tela no aparelho para usar a biometria.',
      AuthOutcome.lockedOut =>
        'Muitas tentativas. Espere um pouco e tente de novo.',
      _ => null,
    };
    if (problem != null) {
      messenger.showSnackBar(SnackBar(content: Text(problem)));
    }
  }

  Future<void> _pickLockAfter(BuildContext context, WidgetRef ref) async {
    final picked = await showChoiceSheet<int>(
      context,
      title: 'Bloquear depois de',
      current: settings.lockAfterSeconds,
      options: [
        for (final s in lockAfterOptions)
          (value: s, label: lockAfterLabel(s), leading: null),
      ],
    );
    if (picked == null) return;
    await ref.read(settingsServiceProvider).setLockAfterSeconds(picked.value);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final enabled = settings.biometricsEnabled;
    return Column(
      children: [
        const Overline('Segurança', height: 40),
        SwitchListTile(
          secondary: const Icon(Icons.fingerprint_rounded),
          title: const Text('Pedir biometria ao abrir'),
          subtitle: const Text('Ou o bloqueio de tela do aparelho'),
          value: enabled,
          onChanged: (on) => _toggle(context, ref, on),
        ),
        ListTile(
          leading: const Icon(Icons.timer_outlined),
          enabled: enabled,
          title: const Text('Bloquear depois de'),
          subtitle: Text(
            '${lockAfterLabel(settings.lockAfterSeconds)} em segundo plano',
          ),
          onTap: () => _pickLockAfter(context, ref),
        ),
      ],
    );
  }
}
