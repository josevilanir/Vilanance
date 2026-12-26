import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('R13.4 o manifesto principal só pede biometria, nunca internet', () {
    final manifest = File(
      'android/app/src/main/AndroidManifest.xml',
    ).readAsStringSync();
    final asked = [
      for (final m in RegExp(
        r'<uses-permission[^>]*android:name="([^"]+)"',
      ).allMatches(manifest))
        m.group(1),
    ];

    expect(asked, ['android.permission.USE_BIOMETRIC']);
  });
}
