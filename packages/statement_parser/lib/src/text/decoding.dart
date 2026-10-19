import 'dart:convert';

/// Decodifica o arquivo como UTF-8; se não for UTF-8 válido, cai para Latin-1
/// (o OFX do BB costuma vir em ISO-8859-1). Remove o BOM.
String decodeStatementBytes(List<int> bytes) {
  String text;
  try {
    text = utf8.decode(bytes);
  } on FormatException {
    text = latin1.decode(bytes);
  }
  return text.startsWith('﻿') ? text.substring(1) : text;
}
