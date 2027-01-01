import 'dart:io';

import 'package:flutter/services.dart';

/// Loads the fonts of the app. Without them a test draws every letter as a
/// square, wider than the real one.
Future<void> loadAppFonts() async {
  final urdu = FontLoader('NotoSansArabic');
  for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
    final font = File('assets/fonts/NotoSansArabic-$weight.ttf')
        .readAsBytesSync();
    urdu.addFont(Future.value(ByteData.sublistView(font)));
  }
  await urdu.load();
  for (final family in ['Inter', 'PlusJakartaSans', 'HaqIcons']) {
    final font = File('assets/fonts/$family.ttf').readAsBytesSync();
    await (FontLoader(
      family,
    )..addFont(Future.value(ByteData.sublistView(font)))).load();
  }
}
