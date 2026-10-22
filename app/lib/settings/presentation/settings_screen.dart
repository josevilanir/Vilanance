import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../shell/routes.dart';
import '../../theme/components.dart';
import '../../theme/input_dialogs.dart';
import '../../theme/money_input.dart';
import '../application/settings_providers.dart';
import '../application/settings_service.dart';
import 'data_section.dart';
import 'security_section.dart';

/// Versão mostrada em "Sobre"; acompanha o `version` do `pubspec.yaml`.
const appVersion = '0.1.0';

/// T07 Ajustes.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _editIncome(
    BuildContext context,
    WidgetRef ref,
    int? current,
  ) async {
    final typed = await showTextInputDialog(
      context,
      title: 'Renda de referência',
      label: 'Base para tetos em %',
      initial: current == null ? '' : formatCents(current),
      keyboardType: TextInputType.number,
      inputFormatters: [CentsInputFormatter()],
    );
    if (typed == null) return;
    final cents = parseCents(typed);
    await ref
        .read(settingsServiceProvider)
        .setReferenceIncome(cents == 0 ? null : cents);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider).value;
    final discreet = ref.watch(discreetModeProvider);
    final income = settings?.referenceIncomeCents;
    Widget link(IconData icon, String title, String route) => ListTile(
      leading: Icon(icon),
      title: Text(title),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: () => context.push(route),
    );
    return Scaffold(
      appBar: AppBar(title: const Text('Ajustes')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          link(Icons.account_balance_outlined, 'Contas', Routes.accounts),
          link(Icons.category_outlined, 'Categorias', Routes.categories),
          link(Icons.tune_rounded, 'Tetos e acompanhamento', Routes.budgets),
          link(Icons.rule_rounded, 'Regras de estabelecimentos', Routes.rules),
          link(
            Icons.history_rounded,
            'Histórico de recebimentos',
            Routes.receiptHistory,
          ),
          const Overline('Preferências', height: 40),
          ListTile(
            leading: const Icon(Icons.payments_outlined),
            title: const Text('Renda de referência'),
            subtitle: Text(
              income == null
                  ? 'Não informada'
                  : formatBrl(income, discreet: discreet),
            ),
            onTap: () => _editIncome(context, ref, income),
          ),
          if (settings != null) SecuritySection(settings: settings),
          const DataSection(),
          const Overline('Sobre', height: 40),
          const AboutListTile(
            icon: Icon(Icons.info_outline_rounded),
            applicationName: 'Vilanance',
            applicationVersion: appVersion,
            aboutBoxChildren: [
              Text(
                'Seus dados ficam criptografados neste aparelho. Nada é '
                'enviado para servidor nenhum.',
              ),
            ],
            child: Text('Sobre o Vilanance'),
          ),
        ],
      ),
    );
  }
}
