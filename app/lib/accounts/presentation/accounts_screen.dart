import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../database/app_database.dart';
import '../../shell/routes.dart';
import '../../theme/tokens.dart';
import '../application/accounts_provider.dart';
import 'account_form_sheet.dart';
import 'account_labels.dart';

/// T08 Contas: criar, editar e arquivar. A cobertura fica no Recebimento; a
/// Carteira é do sistema e não é conferida em fatura.
class AccountsScreen extends ConsumerWidget {
  const AccountsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accounts = ref.watch(accountsProvider).value ?? const [];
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
          for (final account in accounts) _AccountTile(account: account),
        ],
      ),
    );
  }
}

class _AccountTile extends StatelessWidget {
  const _AccountTile({required this.account});

  final AccountRow account;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ListTile(
      title: Text(account.name),
      subtitle: Text(
        account.isSystem
            ? 'Dinheiro · sem conferência'
            : accountKindLabel(account.kind),
      ),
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
