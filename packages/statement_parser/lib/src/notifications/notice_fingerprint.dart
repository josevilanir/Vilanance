import 'dart:convert';

import 'package:crypto/crypto.dart';

String noticeFingerprint({
  required String package,
  required String title,
  required String text,
}) =>
    sha256.convert(utf8.encode(jsonEncode([package, title, text]))).toString();
