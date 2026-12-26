import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class TextShareException implements Exception {
  const TextShareException(this.message);

  final String message;

  @override
  String toString() => message;
}

const _unavailableMessage = 'Não consegui abrir o compartilhar.';
const _busyMessage = 'O compartilhar já está aberto.';

abstract interface class TextSharer {
  Future<void> share(String text);
}

class PlatformTextSharer implements TextSharer {
  const PlatformTextSharer();

  static const _channel = MethodChannel('vilanance/text_share');

  @override
  Future<void> share(String text) async {
    try {
      await _channel.invokeMethod<void>('share', {'text': text});
    } on PlatformException catch (e) {
      throw TextShareException(
        e.code == 'busy' ? _busyMessage : _unavailableMessage,
      );
    } on MissingPluginException {
      throw const TextShareException(_unavailableMessage);
    }
  }
}

final textSharerProvider = Provider<TextSharer>(
  (ref) => const PlatformTextSharer(),
);
