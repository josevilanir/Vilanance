import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../database/app_database.dart';
import '../../transactions/presentation/undo_snack_bar.dart';
import '../application/owner_choice.dart';
import '../application/people_service.dart';
import 'installment_scope_dialog.dart';
import 'owner_sheet.dart';

const _savedMessage = 'Marcação salva';
const _nextInstallmentsNote =
    'As próximas você muda no detalhe, depois de confirmar';
const _saveFailed = 'Não consegui salvar.';

bool isIncomeRow(TransactionRow row) =>
    row.type == TransactionType.income ||
    row.type == TransactionType.transferIn;

Future<void> chooseOwner(
  BuildContext context,
  WidgetRef ref,
  TransactionRow row, {
  required List<PersonShare> shown,
}) async {
  final service = ref.read(peopleServiceProvider);
  final messenger = ScaffoldMessenger.of(context);
  final route = ModalRoute.of(context);
  final navigator = Navigator.of(context, rootNavigator: true);
  try {
    final initial = row.type == TransactionType.refund && shown.isEmpty
        ? await service.suggestRefundShares(row.id)
        : shown;
    if (!context.mounted || !(route?.isCurrent ?? false)) return;
    final choice = await showOwnerSheet(
      context,
      amountCents: row.amountCents,
      current: OwnerChoice.fromShares(initial, row.amountCents),
      isIncome: isIncomeRow(row),
    );
    if (choice == null) return;
    final shares = choice.sharesFor(row.amountCents);
    if (sameShares(shares, shown)) return;
    var andNext = false;
    if (_asksScope(row, shares)) {
      if (!navigator.mounted) return;
      final picked = await showInstallmentScopeDialog(
        navigator.context,
        number: row.installmentNumber!,
        total: row.installmentTotal!,
      );
      if (picked == null) return;
      andNext = picked;
    }
    final undo = isIncomeRow(row)
        ? await _setPayer(service, row.id, shares, before: shown)
        : await _assign(service, row.id, shares, andNext: andNext);
    if (!messenger.mounted) return;
    showUndoSnackBar(
      messenger,
      message: _keepsNext(row, shares)
          ? '$_savedMessage. $_nextInstallmentsNote'
          : _savedMessage,
      actionLabel: 'Desfazer',
      action: undo,
    );
  } on Object catch (error, stack) {
    debugPrint('Falha ao marcar a pessoa: ${error.runtimeType}\n$stack');
    if (!messenger.mounted) return;
    messenger.showSnackBar(const SnackBar(content: Text(_saveFailed)));
  }
}

bool _hasLaterInstallments(TransactionRow row) {
  final number = row.installmentNumber;
  final total = row.installmentTotal;
  return !isIncomeRow(row) && number != null && total != null && number < total;
}

bool _keepsNext(TransactionRow row, List<PersonShare> shares) =>
    _hasLaterInstallments(row) &&
    row.recordStatus == RecordStatus.staging &&
    shares.isEmpty;

bool _asksScope(TransactionRow row, List<PersonShare> shares) =>
    _hasLaterInstallments(row) && !_keepsNext(row, shares);

Future<Future<void> Function()> _assign(
  PeopleService service,
  String id,
  List<PersonShare> shares, {
  required bool andNext,
}) async {
  final result = await service.assign(id, shares, andNext: andNext);
  return () => service.undoAssign(result);
}

Future<Future<void> Function()> _setPayer(
  PeopleService service,
  String id,
  List<PersonShare> shares, {
  required List<PersonShare> before,
}) async {
  Future<void> write(List<PersonShare> payer) => payer.isEmpty
      ? service.unlinkPayment(id)
      : service.linkPayment(id, payer.first.personId);
  await write(shares);
  return () => write(before);
}
