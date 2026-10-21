import 'package:flutter/foundation.dart';

/// Arquivo do banco escolhido ou compartilhado: só nome e bytes. O app nunca
/// grava o arquivo em disco.
@immutable
class StatementFile {
  const StatementFile(this.name, this.bytes);

  final String name;
  final List<int> bytes;
}
