import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../theme/tokens.dart';
import '../application/suggestion_access.dart';
import 'unread_notices.dart';

const _facts = [
  (
    Icons.notifications_none_rounded,
    'O que é lido',
    'Só os avisos do Nubank e do Banco do Brasil que têm um valor. Os dos '
        'outros apps são descartados na hora, sem guardar nada.',
  ),
  (
    Icons.inventory_2_outlined,
    'O que é guardado',
    'O valor, a data e o nome da loja ou de quem recebeu o Pix. O texto do '
        'aviso só espera, criptografado, até você abrir o app; depois, só fica '
        'o que o app não entendeu, por até 30 dias.',
  ),
  (
    Icons.lock_outline_rounded,
    'Nada sai do aparelho',
    'A leitura acontece aqui mesmo, sem internet, e fica criptografada.',
  ),
  (
    Icons.check_circle_outline_rounded,
    'Nada conta sem você',
    'Compras e Pix enviados viram sugestões no Início, e só entram nos números '
        'se você aceitar. Pix recebido, estorno e fatura chegam pelo extrato.',
  ),
];

class SuggestionsSetupScreen extends ConsumerStatefulWidget {
  const SuggestionsSetupScreen({super.key});

  @override
  ConsumerState<SuggestionsSetupScreen> createState() =>
      _SuggestionsSetupScreenState();
}

class _SuggestionsSetupScreenState
    extends ConsumerState<SuggestionsSetupScreen> {
  late final AppLifecycleListener _lifecycle;
  bool _isBusy = false;

  SuggestionAccessNotifier get _access =>
      ref.read(suggestionAccessProvider.notifier);

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: () => _access.refresh());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action, String failure) async {
    if (_isBusy) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _isBusy = true);
    try {
      await action();
    } catch (error, stack) {
      debugPrint('Falha nas sugestões: ${error.runtimeType}\n$stack');
      if (messenger.mounted) {
        messenger.showSnackBar(SnackBar(content: Text(failure)));
      }
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _turnOn() => _run(
    _access.turnOn,
    'Não consegui abrir a permissão. Ela fica nas configurações do Android, em '
    'acesso às notificações.',
  );

  Future<void> _turnOff() =>
      _run(_access.turnOff, 'Não consegui desligar. Tente de novo.');

  Future<void> _openAppInfo() =>
      _run(_access.openAppInfo, 'Não consegui abrir as informações do app.');

  @override
  Widget build(BuildContext context) {
    final access = ref.watch(suggestionAccessProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Sugestões do banco')),
      body: ListView(
        padding: EdgeInsets.only(
          bottom: 32 + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          for (final (icon, title, body) in _facts)
            ListTile(
              leading: Icon(icon),
              title: Text(title),
              subtitle: Text(body),
            ),
          const Divider(height: 24),
          _AccessSwitch(
            access: access,
            onChanged: _isBusy ? null : (on) => on ? _turnOn() : _turnOff(),
          ),
          if (access.hasError)
            TextButton(
              onPressed: _access.refresh,
              child: const Text('Tentar de novo'),
            )
          else if (access.value == SuggestionAccess.permissionMissing)
            _MissingPermission(
              onOpenSettings: _turnOn,
              onOpenAppInfo: _openAppInfo,
              onGiveUp: _turnOff,
            ),
          const UnreadNotices(),
        ],
      ),
    );
  }
}

class _AccessSwitch extends StatelessWidget {
  const _AccessSwitch({required this.access, required this.onChanged});

  final AsyncValue<SuggestionAccess> access;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final current = access.value;
    final (status, isProblem) = switch (current) {
      _ when access.hasError => ('Não consegui ler a situação', true),
      SuggestionAccess.on => ('Ligado', false),
      SuggestionAccess.permissionMissing => ('Falta a permissão', true),
      SuggestionAccess.off || null => ('Desligado', false),
    };
    return SwitchListTile(
      secondary: const Icon(Icons.notifications_active_outlined),
      title: const Text('Ler os avisos do banco'),
      subtitle: Text(
        status,
        style: isProblem ? TextStyle(color: context.colors.warning) : null,
      ),
      value: !access.hasError && current == SuggestionAccess.on,
      onChanged: access.hasError || current == null ? null : onChanged,
    );
  }
}

class _MissingPermission extends StatelessWidget {
  const _MissingPermission({
    required this.onOpenSettings,
    required this.onOpenAppInfo,
    required this.onGiveUp,
  });

  final VoidCallback onOpenSettings;
  final VoidCallback onOpenAppInfo;
  final VoidCallback onGiveUp;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Na tela do Android, permita que o Vilanance leia as notificações.\n\n'
          'Se aparecer "Configuração restrita", abra as informações do app, '
          'toque nos três pontos no alto, escolha "Permitir configurações '
          'restritas" e volte aqui.',
        ),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: onOpenSettings,
          child: const Text('Abrir a permissão'),
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: onOpenAppInfo,
          child: const Text('Informações do app'),
        ),
        TextButton(onPressed: onGiveUp, child: const Text('Deixar desligado')),
      ],
    ),
  );
}
