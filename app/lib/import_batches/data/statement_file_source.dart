import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'statement_file.dart';

/// O arquivo não pôde ser lido (grande demais, sem permissão).
class StatementFileException implements Exception {
  const StatementFileException(this.message);

  final String message;

  @override
  String toString() => message;
}

const _unreadableMessage = 'Não foi possível ler o arquivo';

String _messageFor(String? code) => switch (code) {
  'too_large' => 'Arquivo maior que 5 MB',
  'unreadable' => _unreadableMessage,
  'busy' => 'Já há uma escolha de arquivo aberta',
  'unavailable' => 'Não foi possível abrir o seletor de arquivos',
  _ => 'Algo deu errado com o arquivo',
};

/// Fronteira com o Android e o iOS: escolher um arquivo e receber o que
/// veio do share sheet. Os testes trocam por um falso.
abstract interface class StatementFileSource {
  /// Abre o seletor de arquivos. Nulo se a pessoa voltou sem escolher.
  Future<StatementFile?> pick();

  /// O arquivo que abriu o app pelo share sheet, uma vez só.
  Future<StatementFile?> takeShared();

  /// Arquivos compartilhados com o app já aberto.
  Stream<StatementFile> get shared;
}

/// `MainActivity.kt`, canal `vilanance/statement_files`.
class PlatformStatementFileSource implements StatementFileSource {
  PlatformStatementFileSource() {
    _channel.setMethodCallHandler(_onCall);
  }

  static const _channel = MethodChannel('vilanance/statement_files');
  final _shared = StreamController<StatementFile>.broadcast();

  @override
  Future<StatementFile?> pick() => _invoke('pick');

  @override
  Future<StatementFile?> takeShared() => _invoke('takeShared');

  @override
  Stream<StatementFile> get shared => _shared.stream;

  Future<StatementFile?> _invoke(String method) async {
    try {
      final reply = await _channel.invokeMethod<Object?>(method);
      return reply == null ? null : _toFile(reply);
    } on PlatformException catch (e) {
      throw StatementFileException(_messageFor(e.code));
    }
  }

  Future<void> _onCall(MethodCall call) async {
    switch (call.method) {
      case 'shared':
        try {
          _shared.add(_toFile(call.arguments));
        } on StatementFileException catch (e) {
          _shared.addError(e);
        }
      case 'sharedError':
        final code = switch (call.arguments) {
          {'code': final String code} => code,
          _ => null,
        };
        _shared.addError(StatementFileException(_messageFor(code)));
    }
  }

  void dispose() {
    _channel.setMethodCallHandler(null);
    unawaited(_shared.close());
  }
}

StatementFile _toFile(Object? reply) => switch (reply) {
  {'name': final String name, 'bytes': final Uint8List bytes} => StatementFile(
    name,
    bytes,
  ),
  _ => throw const StatementFileException(_unreadableMessage),
};

final statementFileSourceProvider = Provider<StatementFileSource>((ref) {
  final source = PlatformStatementFileSource();
  ref.onDispose(source.dispose);
  return source;
});
