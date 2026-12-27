import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../notification_suggestions/data/bank_notifications_bridge.dart';
import '../../shell/routes.dart';
import '../../theme/components.dart';
import '../application/settings_providers.dart';
import 'data_section.dart';
import 'security_section.dart';

/// Versão mostrada em "Sobre"; acompanha o `version` do `pubspec.yaml`.
const appVersion = '0.1.0';

/// T07 Ajustes.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider).value;
    Widget link(IconData icon, String title, String route) => ListTile(
      leading: Icon(icon),
      title: Text(title),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: () => context.push(route),
    );
    return Scaffold(
      appBar: AppBar(title: const Text('Ajustes')),
      body: ListView(
        padding: EdgeInsets.only(
          bottom: 32 + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          const Overline('Seus bancos', height: 40),
          link(Icons.account_balance_outlined, 'Contas', Routes.accounts),
          link(
            Icons.history_rounded,
            'Histórico de recebimentos',
            Routes.receiptHistory,
          ),
          if (ref.watch(bankNotificationsBridgeProvider).isSupported)
            link(
              Icons.notifications_active_outlined,
              'Sugestões do banco',
              Routes.bankSuggestions,
            ),
          const Overline('Categorias e regras', height: 40),
          link(Icons.category_outlined, 'Categorias', Routes.categories),
          link(Icons.rule_rounded, 'Regras de estabelecimentos', Routes.rules),
          const Overline('Controle do mês', height: 40),
          link(Icons.tune_rounded, 'Tetos e acompanhamento', Routes.budgets),
          link(Icons.savings_outlined, 'Investimentos', Routes.investments),
          link(Icons.people_outline_rounded, 'Pessoas', Routes.people),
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
