import 'package:flutter/services.dart';

Future<void> loadAppFonts() async {
  final loader = FontLoader('HankenGrotesk');
  for (final weight in ['Regular', 'Medium', 'SemiBold']) {
    loader.addFont(rootBundle.load('assets/fonts/HankenGrotesk-$weight.ttf'));
  }
  await loader.load();
}
