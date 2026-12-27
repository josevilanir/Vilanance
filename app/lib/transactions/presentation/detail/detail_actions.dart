import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../database/database_provider.dart';
import '../../../theme/category_badge.dart';
import '../../../theme/choice_sheet.dart';
import '../../../theme/input_dialogs.dart';
import '../../../theme/money_input.dart';
import '../../application/detail_providers.dart';
import '../../application/transactions_service.dart';
import '../investment_refusal.dart';
import '../undo_snack_bar.dart';
import 'apply_scope_dialog.dart';

/// Fluxos do T04: cada um abre o diálogo certo e chama o serviço, que é quem
/// valida (R7.2, R11.8, R11.10, edição só de manual aberto).
class DetailActions {
  DetailActions(this.context, this.ref, this.detail);

  final BuildContext context;
  final WidgetRef ref;
  final TransactionDetail detail;

  TransactionsService get _service => ref.read(transactionsServiceProvider);
  String get _id => detail.row.id;

  /// Nome: texto e depois D01.
  Future<void> editDescription() async {
    final name = await showTextInputDialog(
      context,
      title: 'Descrição',
      initial: detail.row.cleanDescription,
    );
    if (name == null || name.trim().isEmpty) return;
    if (name.trim() == detail.row.cleanDescription) return;
    await _recategorize(newDescription: name.trim());
  }

  /// Categoria: lista e depois D01 (R7.2).
  Future<void> editCategory() async {
    final nature = categoryNatureOf(
      amountCents: detail.row.amountCents,
      type: detail.row.type,
    );
    final picked = await showChoiceSheet<String?>(
      context,
      title: 'Categoria',
      current: detail.row.categoryId,
      options: [
        for (final c in detail.categories)
          if (!c.archived && c.nature == nature)
            (
              value: c.id,
              label: c.name,
              leading: CategoryBadge(icon: c.icon, hue: c.colorHue, size: 32),
            ),
      ],
    );
    final id = picked?.value;
    if (id == null || id == detail.row.categoryId) return;
    await _recategorize(newCategoryId: id);
  }

  Future<void> _recategorize({
    String? newDescription,
    String? newCategoryId,
  }) async {
    if (!context.mounted) return;
    final id = _id;
    final service = _service;
    final messenger = ScaffoldMessenger.of(context);
    final affected = await service.countSameMerchant(id);
    if (affected == 1) {
      final proposal = await service.proposeRule(
        id,
        newDescription: newDescription,
        newCategoryId: newCategoryId,
      );
      try {
        await service.recategorize(
          id,
          scope: ApplyScope.onlyThis,
          newDescription: newDescription,
          newCategoryId: newCategoryId,
        );
      } on SharedInvestmentException {
        _refuseInvestment(messenger, newCategoryId, isMany: false);
        return;
      }
      if (!messenger.mounted) return;
      showUndoSnackBar(
        messenger,
        message: newDescription != null
            ? 'Descrição atualizada'
            : 'Categoria atualizada',
        actionLabel: 'Criar regra',
        failureMessage: 'Não consegui criar a regra.',
        action: () => service.addRule(proposal),
      );
      return;
    }
    if (!context.mounted) return;
    final scope = await showApplyScopeDialog(
      context,
      merchant: detail.row.cleanDescription,
      affected: affected,
      from: detail.category,
      to: detail.categories.where((c) => c.id == newCategoryId).firstOrNull,
    );
    if (scope == null) return;
    try {
      await service.recategorize(
        id,
        scope: scope,
        newDescription: newDescription,
        newCategoryId: newCategoryId,
      );
    } on SharedInvestmentException {
      _refuseInvestment(
        messenger,
        newCategoryId,
        isMany: scope != ApplyScope.onlyThis,
      );
    }
  }

  void _refuseInvestment(
    ScaffoldMessengerState messenger,
    String? categoryId, {
    required bool isMany,
  }) => showInvestmentRefusal(
    messenger,
    categoryName: detail.categories.firstWhere((c) => c.id == categoryId).name,
    isMany: isMany,
  );

  Future<void> editNote() async {
    final note = await showTextInputDialog(
      context,
      title: 'Observação',
      initial: detail.row.note ?? '',
      maxLines: 3,
    );
    if (note != null) await _service.setNote(_id, note);
  }

  Future<void> editAmount() async {
    final text = await showTextInputDialog(
      context,
      title: 'Valor',
      initial: formatCents(detail.row.amountCents.abs()),
      keyboardType: TextInputType.number,
      inputFormatters: [CentsInputFormatter()],
    );
    final cents = text == null ? 0 : parseCents(text);
    if (cents > 0) await _service.editManual(_id, amountCents: cents);
  }

  /// Data futura não se escolhe (R9.11).
  Future<void> editDate() async {
    final now = ref.read(clockProvider)();
    final picked = await showDatePicker(
      context: context,
      initialDate: detail.row.purchaseDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year, now.month, now.day),
    );
    if (picked != null) await _service.editManual(_id, date: picked);
  }

  /// Também é o "Mudar conta" do R11.8.
  Future<void> changeAccount() async {
    final picked = await showChoiceSheet<String?>(
      context,
      title: 'Conta',
      current: detail.row.accountId,
      options: [
        for (final a in detail.accounts.where((a) => !a.archived))
          (value: a.id, label: a.name, leading: null),
      ],
    );
    final id = picked?.value;
    if (id != null && id != detail.row.accountId) {
      await _service.editManual(_id, accountId: id);
    }
  }

  Future<void> setOwnTransfer(bool value) async {
    final service = _service;
    final messenger = ScaffoldMessenger.of(context);
    final change = await service.setOwnTransfer(_id, value: value);
    if (change == null || !messenger.mounted) return;
    showUndoSnackBar(
      messenger,
      message: 'Marcação de pessoa removida',
      actionLabel: 'Desfazer',
      action: () => service.undoOwnTransfer(change),
    );
  }

  /// R11.8 "Manter".
  Future<void> keepWaiting() => _service.keepWaiting(_id);

  /// R11.10 "Separar".
  Future<void> separate() => _service.separate(_id);

  Future<void> delete() async {
    final id = _id;
    final service = _service;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final route = ModalRoute.of(context);
    final deleted = await service.delete({id});
    if (deleted.rows.isEmpty) return;
    if (route?.isCurrent ?? false) navigator.pop();
    if (!messenger.mounted) return;
    showUndoSnackBar(
      messenger,
      message: 'Lançamento excluído',
      actionLabel: 'Desfazer',
      action: () => service.restore(deleted),
    );
  }
}
