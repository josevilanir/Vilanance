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

/// Fronteira com o Android: escolher um arquivo (Etapa 1) e receber o que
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
      final file = await _channel.invokeMapMethod<String, Object?>(method);
      return file == null ? null : _toFile(file);
    } on PlatformException catch (e) {
      throw StatementFileException(e.message ?? e.code);
    }
  }

  Future<void> _onCall(MethodCall call) async {
    switch (call.method) {
      case 'shared':
        _shared.add(_toFile((call.arguments as Map).cast<String, Object?>()));
      case 'sharedError':
        final error = (call.arguments as Map).cast<String, Object?>();
        _shared.addError(StatementFileException(error['message']! as String));
    }
  }

  void dispose() {
    _channel.setMethodCallHandler(null);
    unawaited(_shared.close());
  }
}

StatementFile _toFile(Map<String, Object?> map) =>
    StatementFile(map['name']! as String, map['bytes']! as Uint8List);

final statementFileSourceProvider = Provider<StatementFileSource>((ref) {
  final source = PlatformStatementFileSource();
  ref.onDispose(source.dispose);
  return source;
});
