import 'package:drift/drift.dart' show Value;
import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../database/app_database.dart';
import '../../database/database_provider.dart';
import '../../transactions/presentation/undo_snack_bar.dart';
import '../application/people_service.dart';
import 'balance_text.dart';
import 'confirm_person_dialog.dart';
import 'rename_person_dialog.dart';
import 'share_preview_sheet.dart';

Future<void> renamePerson(BuildContext context, PersonRow person) =>
    showDialog<void>(
      context: context,
      builder: (_) => RenamePersonDialog(person: person),
    );

Future<void> chargePerson(
  BuildContext context,
  WidgetRef ref,
  PersonRow person, {
  required bool discreet,
}) async {
  if (!discreet) return showSharePreviewSheet(context, person.id);
  final settings = ref.read(settingsRepositoryProvider);
  showUndoSnackBar(
    ScaffoldMessenger.of(context),
    message: chargeNeedsValuesMessage,
    actionLabel: 'Desligar',
    action: () =>
        settings.update(const AppSettingsCompanion(discreetMode: Value(false))),
    failureMessage: 'Não consegui desligar o modo discreto.',
  );
}

Future<void> archivePerson(
  BuildContext context,
  WidgetRef ref,
  PersonRow person,
  PersonBalance balance, {
  required bool discreet,
}) async {
  final service = ref.read(peopleServiceProvider);
  final messenger = ScaffoldMessenger.of(context);
  if (balance.hasDebt) {
    final lines = balanceLines(person.name, balance, discreet: discreet);
    final confirmed = await confirmPersonAction(
      context,
      title: 'Arquivar ${person.name}?',
      body:
          '${lines.join('\n')}\n\nArquivar não apaga a dívida: ela continua '
          'em Pessoas.',
      action: 'Arquivar',
    );
    if (!confirmed) return;
  }
  await _report(messenger, 'Não consegui arquivar.', () async {
    await service.archive(person.id);
    if (!messenger.mounted) return;
    showUndoSnackBar(
      messenger,
      message: 'Pessoa arquivada',
      actionLabel: 'Desfazer',
      action: () => service.unarchive(person.id),
    );
  });
}

Future<void> unarchivePerson(
  BuildContext context,
  WidgetRef ref,
  PersonRow person,
) {
  final service = ref.read(peopleServiceProvider);
  return _report(
    ScaffoldMessenger.of(context),
    'Não consegui reativar.',
    () => service.unarchive(person.id),
  );
}

Future<void> waivePersonBalance(
  BuildContext context,
  WidgetRef ref,
  PersonRow person,
  PersonBalance balance, {
  required bool discreet,
}) async {
  final service = ref.read(peopleServiceProvider);
  final messenger = ScaffoldMessenger.of(context);
  final total = moneyText(balance.totalCents, discreet: discreet);
  final future = balance.futureCents != 0
      ? ', contando as parcelas futuras'
      : '';
  final confirmed = await confirmPersonAction(
    context,
    title: 'Não vai receber?',
    body:
        'Você deixa de cobrar $total de ${person.name}$future. O valor volta '
        'para os seus gastos no mês de cada compra.',
    action: 'Não vou receber',
  );
  if (!confirmed) return;
  await _report(messenger, 'Não consegui salvar.', () async {
    final result = await service.waive(person.id);
    if (!messenger.mounted || result.entries.isEmpty) return;
    final waived = moneyText(result.waivedCents, discreet: discreet);
    showUndoSnackBar(
      messenger,
      message: 'Você deixou de cobrar $waived',
      actionLabel: 'Desfazer',
      action: () => service.undoWaive(result),
    );
  });
}

Future<void> _report(
  ScaffoldMessengerState messenger,
  String failure,
  Future<void> Function() action,
) async {
  try {
    await action();
  } on Object catch (error, stack) {
    debugPrint('Falha na ação da pessoa: ${error.runtimeType}\n$stack');
    if (!messenger.mounted) return;
    messenger.showSnackBar(SnackBar(content: Text(failure)));
  }
}
