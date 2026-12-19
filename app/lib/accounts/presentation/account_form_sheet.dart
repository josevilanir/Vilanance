import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../database/app_database.dart';
import '../../theme/tokens.dart';
import '../application/accounts_service.dart';
import 'account_fields.dart';
import 'account_labels.dart';

/// T08: criar uma conta ou editar nome e dias de uma existente.
Future<void> showAccountForm(BuildContext context, {AccountRow? account}) =>
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => AccountFormSheet(account: account),
    );

class AccountFormSheet extends ConsumerStatefulWidget {
  const AccountFormSheet({super.key, this.account});

  /// Nula = nova conta.
  final AccountRow? account;

  @override
  ConsumerState<AccountFormSheet> createState() => _AccountFormSheetState();
}

class _AccountFormSheetState extends ConsumerState<AccountFormSheet> {
  late final _name = TextEditingController(text: widget.account?.name ?? '');
  late Institution _institution =
      widget.account?.institution ?? Institution.nubank;
  late AccountKind _kind = widget.account?.kind ?? AccountKind.creditCard;
  late int? _closingDay = widget.account?.closingDay;
  late int? _dueDay = widget.account?.dueDay;
  String? _error;

  bool get _isNew => widget.account == null;
  bool get _isCard => _kind == AccountKind.creditCard;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final service = ref.read(accountsServiceProvider);
    final closing = _isCard ? _closingDay : null;
    final due = _isCard ? _dueDay : null;
    try {
      if (_isNew) {
        await service.create(
          name: _name.text,
          institution: _institution,
          kind: _kind,
          closingDay: closing,
          dueDay: due,
        );
      } else {
        await service.update(
          widget.account!.id,
          name: _name.text,
          closingDay: closing,
          dueDay: due,
        );
      }
      if (mounted) Navigator.pop(context);
    } on AccountRejected catch (e) {
      setState(() => _error = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final error = _error;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          24,
          0,
          24,
          24 + MediaQuery.paddingOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _isNew ? 'Nova conta' : 'Editar conta',
              style: text.titleLarge,
            ),
            const SizedBox(height: 16),
            TextField(
              key: const Key('conta-nome'),
              controller: _name,
              decoration: const InputDecoration(labelText: 'Nome'),
            ),
            const SizedBox(height: 16),
            ChoiceChipsRow<Institution>(
              values: const [
                Institution.nubank,
                Institution.bancoDoBrasil,
                Institution.other,
              ],
              selected: _institution,
              label: institutionLabel,
              onSelected: _isNew
                  ? (v) => setState(() => _institution = v)
                  : null,
            ),
            const SizedBox(height: 8),
            ChoiceChipsRow<AccountKind>(
              values: const [AccountKind.creditCard, AccountKind.checking],
              selected: _kind,
              label: accountKindLabel,
              onSelected: _isNew ? (v) => setState(() => _kind = v) : null,
            ),
            if (_isCard)
              Row(
                children: [
                  Expanded(
                    child: BillingDayField(
                      key: const Key('conta-fechamento'),
                      label: 'Fecha dia',
                      initial: _closingDay,
                      onChanged: (d) => _closingDay = d,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: BillingDayField(
                      key: const Key('conta-vencimento'),
                      label: 'Vence dia',
                      initial: _dueDay,
                      onChanged: (d) => _dueDay = d,
                    ),
                  ),
                ],
              ),
            if (error != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  error,
                  style: text.bodySmall!.copyWith(color: context.colors.danger),
                ),
              ),
            const SizedBox(height: 24),
            FilledButton(onPressed: _save, child: const Text('Salvar')),
          ],
        ),
      ),
    );
  }
}
