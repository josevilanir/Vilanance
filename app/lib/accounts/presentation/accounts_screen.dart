import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../database/app_database.dart';
import '../../import_batches/application/coverage_providers.dart';
import '../../l10n/dates.dart';
import '../../shell/routes.dart';
import '../../theme/tokens.dart';
import '../application/accounts_provider.dart';
import 'account_form_sheet.dart';
import 'account_labels.dart';

/// T08 Contas: tipo e cobertura de cada conta; a Carteira é do sistema e não
/// é conferida em fatura.
class AccountsScreen extends ConsumerWidget {
  const AccountsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accounts = ref.watch(accountsProvider).value ?? const [];
    final coverage = {
      for (final (:account, :coveredUntil)
          in ref.watch(accountCoverageProvider).value ??
              const <AccountCoverage>[])
        account.id: coveredUntil,
    };
    return Scaffold(
      appBar: AppBar(
        title: const Text('Contas'),
        actions: [
          IconButton(
            tooltip: 'Nova conta',
            icon: const Icon(Icons.add_rounded),
            onPressed: () => showAccountForm(context),
          ),
        ],
      ),
      body: ListView(
        children: [
          for (final account in accounts)
            _AccountTile(account: account, coveredUntil: coverage[account.id]),
        ],
      ),
    );
  }
}

class _AccountTile extends StatelessWidget {
  const _AccountTile({required this.account, required this.coveredUntil});

  final AccountRow account;
  final DateTime? coveredUntil;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final covered = coveredUntil;
    final subtitle = account.isSystem
        ? 'Dinheiro · sem conferência'
        : '${accountKindLabel(account.kind)} · '
              '${covered == null ? 'nada recebido ainda' : 'recebido até ${dayMonth(covered)}'}';
    return ListTile(
      title: Text(account.name),
      subtitle: Text(subtitle),
      trailing: account.isSystem
          ? Chip(
              label: const Text('Sistema'),
              labelStyle: TextStyle(color: c.textVariant),
              visualDensity: VisualDensity.compact,
            )
          : const Icon(Icons.chevron_right_rounded),
      onTap: account.isSystem
          ? null
          : () => context.push(Routes.account(account.id)),
    );
  }
}
