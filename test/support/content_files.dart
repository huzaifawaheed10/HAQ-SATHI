import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';

/// Where the draft articles are: Android adds this folder to debug builds only.
const draftFilePath =
    'android/app/src/debug/assets/flutter_assets/'
    'assets/content/articles_draft_UNREVIEWED.json';

/// The app's content files read from the repository, as a phone would see them
/// in a debug build. [reviewed] stands in for the reviewed file.
final class ContentFiles extends CachingAssetBundle {
  ContentFiles({this.reviewed});

  final List<Map<String, Object?>>? reviewed;
  final asked = <String>[];

  // Flutter decodes a large file on another thread, which a widget test does
  // not wait for.
  @override
  Future<String> loadString(String key, {bool cache = true}) async =>
      utf8.decode(Uint8List.sublistView(await load(key)));

  @override
  Future<ByteData> load(String key) async {
    asked.add(key);
    final Uint8List bytes;
    if (key == 'assets/content/articles_draft_UNREVIEWED.json') {
      bytes = File(draftFilePath).readAsBytesSync();
    } else if (reviewed case final entries?
        when key.endsWith('reviewed.json')) {
      bytes = utf8.encode(jsonEncode(entries));
    } else {
      bytes = File(key).readAsBytesSync();
    }
    return ByteData.sublistView(bytes);
  }
}
