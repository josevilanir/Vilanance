import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// A Hanken Grotesk é OFL: a licença precisa aparecer na tela de licenças.
void registerFontLicense() {
  LicenseRegistry.addLicense(() async* {
    final text = await rootBundle.loadString('assets/fonts/OFL.txt');
    yield LicenseEntryWithLineBreaks(const ['Hanken Grotesk'], text);
  });
}
