import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../database/app_database.dart';
import '../../import_batches/application/import_batch_providers.dart';
import '../../import_batches/presentation/receive_actions.dart';
import '../../import_batches/presentation/staging_strip.dart';
import '../../l10n/dates.dart';
import '../../shell/routes.dart';
import '../../settings/application/settings_providers.dart';
import '../../theme/components.dart';
import '../../theme/tokens.dart';
import '../application/accounts_provider.dart';
import '../application/accounts_service.dart';
import '../application/card_statements_provider.dart';
import 'account_form_sheet.dart';
import 'account_labels.dart';

/// T08 detalhe da conta: editar, arquivar e, no cartão, as faturas por mês
/// com total lido × total impresso.
class AccountDetailScreen extends ConsumerWidget {
  const AccountDetailScreen({required this.id, super.key});

  final String id;

  Future<void> _archive(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Arquivar conta?'),
        content: const Text(
          'Ela sai das listas e do "+ Lançar". Os lançamentos continuam.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Arquivar'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    try {
      await ref.read(accountsServiceProvider).archive(id);
      if (context.mounted) context.pop();
    } on AccountRejected catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accounts = ref.watch(accountsProvider).value ?? const [];
    final account = accounts.where((a) => a.id == id).firstOrNull;
    if (account == null) return Scaffold(appBar: AppBar());
    return Scaffold(
      appBar: AppBar(
        title: Text(account.name),
        actions: [
          IconButton(
            tooltip: 'Editar',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => showAccountForm(context, account: account),
          ),
          IconButton(
            tooltip: 'Arquivar',
            icon: const Icon(Icons.archive_outlined),
            onPressed: () => _archive(context, ref),
          ),
        ],
      ),
      body: ListView(
        children: [
          ListTile(
            title: Text(accountKindLabel(account.kind)),
            subtitle: Text(_details(account)),
          ),
          if (account.kind.isImportable) _ImportAction(accountId: id),
          if (account.kind == AccountKind.creditCard) ...[
            const SectionHeader('Faturas'),
            _Statements(accountId: id),
          ],
        ],
      ),
    );
  }

  String _details(AccountRow a) => [
    institutionLabel(a.institution),
    if (a.closingDay != null) 'fecha dia ${a.closingDay}',
    if (a.dueDay != null) 'vence dia ${a.dueDay}',
  ].join(' · ');
}

class _ImportAction extends ConsumerStatefulWidget {
  const _ImportAction({required this.accountId});

  final String accountId;

  @override
  ConsumerState<_ImportAction> createState() => _ImportActionState();
}

class _ImportActionState extends ConsumerState<_ImportAction> {
  bool _isImporting = false;

  @override
  Widget build(BuildContext context) {
    final staging = ref.watch(stagingBatchProvider);
    if (!staging.hasValue && !staging.hasError) return const SizedBox.shrink();
    if (staging.value != null) return const StagingStrip();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: FilledButton.icon(
        onPressed: _isImporting ? null : _import,
        icon: const Icon(Icons.file_upload_outlined),
        label: const Text('Importar extrato'),
      ),
    );
  }

  Future<void> _import() async {
    if (_isImporting) return;
    setState(() => _isImporting = true);
    try {
      final started = await ReceiveActions(
        context,
        ref,
      ).pickAndStart(suggestedAccountId: widget.accountId);
      if (started && mounted) await context.push(Routes.receipt);
    } finally {
      if (mounted) setState(() => _isImporting = false);
    }
  }
}

class _Statements extends ConsumerWidget {
  const _Statements({required this.accountId});

  final String accountId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statements =
        ref.watch(cardStatementsProvider(accountId)).value ?? const [];
    final discreet = ref.watch(discreetModeProvider);
    final c = context.colors;
    if (statements.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Text(
          'Nenhuma fatura recebida ainda.',
          style: TextStyle(color: c.textVariant),
        ),
      );
    }
    String money(int cents) => formatBrl(cents, discreet: discreet);
    return Column(
      children: [
        for (final s in statements)
          ListTile(
            title: Text(monthTitle(s.referenceMonth)),
            subtitle: Text(
              'Lido ${money(s.readTotalCents)} · impresso '
              '${s.printedTotalCents == null ? '—' : money(s.printedTotalCents!)}',
            ),
            trailing: switch (s.differenceCents) {
              null => Text('Sem total', style: TextStyle(color: c.textVariant)),
              0 => Text('Confere', style: TextStyle(color: c.positive)),
              final d => Text(
                'Diferença ${money(d.abs())}',
                style: TextStyle(color: c.warning),
              ),
            },
          ),
      ],
    );
  }
}
