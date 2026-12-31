import 'dart:io';

import 'package:flutter/services.dart';

/// Loads the fonts of the app. Without them a test draws every letter as a
/// square, wider than the real one.
Future<void> loadAppFonts() async {
  for (final family in [
    'Inter',
    'PlusJakartaSans',
    'NotoNastaliqUrdu',
    'HaqIcons',
  ]) {
    final font = File('assets/fonts/$family.ttf').readAsBytesSync();
    await (FontLoader(
      family,
    )..addFont(Future.value(ByteData.sublistView(font)))).load();
  }
}
