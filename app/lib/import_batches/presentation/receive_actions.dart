import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/dates.dart';
import '../../theme/choice_sheet.dart';
import '../../theme/input_dialogs.dart';
import '../application/receive_service.dart';
import '../data/statement_file.dart';
import '../data/statement_file_source.dart';

const openFailedMessage = 'Não consegui abrir o arquivo. Tente de novo.';
const _receiveFailedMessage = 'Não consegui receber o arquivo. Tente de novo.';

void logReceiveError(Object error, StackTrace stack) =>
    debugPrint('Falha ao receber arquivo: ${error.runtimeType}\n$stack');

/// T05: do arquivo escolhido ou compartilhado até o lote em
/// staging, com as mensagens das validações (R4.2, R4.7, R5.1).
class ReceiveActions {
  ReceiveActions(this.context, this.ref);

  final BuildContext context;
  final WidgetRef ref;

  ReceiveService get _service => ref.read(receiveServiceProvider);

  /// "Escolher arquivo" ou "Receber" de uma conta ([suggestedAccountId]).
  /// Verdadeiro se há um lote em staging no fim.
  Future<bool> pickAndStart({String? suggestedAccountId}) async {
    final StatementFile? file;
    try {
      file = await ref.read(statementFileSourceProvider).pick();
    } on StatementFileException catch (e) {
      _say('Não consegui abrir o arquivo: $e.');
      return false;
    } catch (error, stack) {
      logReceiveError(error, stack);
      _say(openFailedMessage);
      return false;
    }
    if (file == null) return false;
    return start(file, suggestedAccountId: suggestedAccountId);
  }

  /// Arquivo escolhido ou vindo do share sheet.
  Future<bool> start(StatementFile file, {String? suggestedAccountId}) async {
    try {
      return await _receive(file, suggestedAccountId);
    } catch (error, stack) {
      logReceiveError(error, stack);
      _say(_receiveFailedMessage);
      return false;
    }
  }

  Future<bool> _receive(StatementFile file, String? suggestedAccountId) async {
    final outcome = await _service.start(
      file,
      suggestedAccountId: suggestedAccountId,
    );
    if (!context.mounted) return false;
    switch (outcome) {
      case ReceiveStarted():
        return true;
      case ReceiveUnsupported(:final reason):
        _say(
          'Não consegui ler este arquivo ($reason). Use o CSV ou o OFX '
          'exportado pelo app do banco.',
        );
      case ReceiveAlreadyReceived(:final receivedAt):
        _say('Este arquivo já foi recebido em ${dayMonth(receivedAt)}.');
      case ReceivePending():
        _say('Termine ou descarte o recebimento pendente antes de outro.');
        return true;
      case ReceiveNeedsAccount():
        return _chooseAccount(outcome);
    }
    return false;
  }

  /// R4.2: o arquivo não disse de qual conta é.
  Future<bool> _chooseAccount(ReceiveNeedsAccount pending) async {
    const create = '';
    final kind = pending.statement.accountKind;
    final picked = await showChoiceSheet<String>(
      context,
      title: kind == AccountKind.creditCard
          ? 'De qual cartão é esta fatura?'
          : 'De qual conta é este extrato?',
      options: [
        for (final a in pending.candidates)
          (value: a.id, label: a.name, leading: null),
        (
          value: create,
          label:
              'Criar conta “${defaultAccountName(pending.statement.institution, kind)}”',
          leading: const Icon(Icons.add_rounded),
        ),
      ],
      current: '-',
    );
    if (picked == null || !context.mounted) return false;
    if (picked.value != create) {
      await _service.startWithAccount(
        pending.file,
        pending.statement,
        picked.value,
      );
      return true;
    }
    final name = await showTextInputDialog(
      context,
      title: 'Nova conta',
      label: 'Nome',
      initial: defaultAccountName(pending.statement.institution, kind),
    );
    if (name == null || name.trim().isEmpty) return false;
    await _service.startWithNewAccount(
      pending.file,
      pending.statement,
      name: name,
    );
    return true;
  }

  void _say(String message) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}

/// "Nubank Cartão", "Banco do Brasil Conta".
String defaultAccountName(Institution institution, AccountKind kind) {
  final bank = switch (institution) {
    Institution.nubank => 'Nubank',
    Institution.bancoDoBrasil => 'Banco do Brasil',
    Institution.other || Institution.none => 'Banco',
  };
  return kind == AccountKind.creditCard ? '$bank Cartão' : '$bank Conta';
}
