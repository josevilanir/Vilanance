import 'package:flutter/material.dart';

const undoSnackBarDuration = Duration(seconds: 5);
const undoFailedMessage = 'Não consegui desfazer.';

void showUndoSnackBar(
  ScaffoldMessengerState messenger, {
  required String message,
  required String actionLabel,
  required Future<void> Function() action,
  String failureMessage = undoFailedMessage,
}) {
  Future<void> run() async {
    try {
      await action();
    } catch (error, stack) {
      debugPrint('Falha na ação do aviso: ${error.runtimeType}\n$stack');
      if (!messenger.mounted) return;
      messenger.showSnackBar(SnackBar(content: Text(failureMessage)));
    }
  }

  messenger
    ..clearSnackBars()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        duration: undoSnackBarDuration,
        persist: false,
        action: SnackBarAction(label: actionLabel, onPressed: run),
      ),
    );
}
