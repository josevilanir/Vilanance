import 'dart:async';

import 'package:vilanance/people/data/text_sharer.dart';

class FakeTextSharer implements TextSharer {
  final texts = <String>[];

  Object? error;

  Completer<void>? pending;

  @override
  Future<void> share(String text) async {
    texts.add(text);
    if (pending case final pending?) await pending.future;
    if (error case final error?) throw error;
  }
}
