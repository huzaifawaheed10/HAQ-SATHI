import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/rights/data/bundled_rights_content_repository.dart';

import '../../support/content_files.dart';

Map<String, Object?> _entry(String no, Object? reviewedBy) => {
  'no': no,
  'title': 'Synthetic $no',
  'category': 'police',
  'keywords': ['word'],
  'simpleEn': 'Synthetic summary.',
  'simpleUr': 'مصنوعی خلاصہ۔',
  'reviewedBy': reviewedBy,
};

void main() {
  test('a release build shows reviewed articles only, never a draft', () async {
    final files = ContentFiles(
      reviewed: [
        _entry('9', 'Synthetic Reviewer'),
        _entry('10', null),
        _entry('11', '  '),
      ],
    );
    final articles = await BundledRightsContentRepository(
      bundle: files,
      drafts: false,
    ).articles();

    expect([for (final a in articles) a.no], ['9']);
    expect(files.asked, [reviewedRightsAssetPath]);
  });

  test('a debug build shows the drafts', () async {
    final files = ContentFiles();
    final articles = await BundledRightsContentRepository(
      bundle: files,
      drafts: true,
    ).articles();

    expect(articles, hasLength(25));
    expect(files.asked, [draftRightsAssetPath]);
  });

  test('every article in the file of a release has a reviewer', () {
    final entries =
        jsonDecode(File(reviewedRightsAssetPath).readAsStringSync()) as List;
    for (final entry in entries) {
      expect((entry as Map)['reviewedBy'], isA<String>());
      expect((entry['reviewedBy'] as String).trim(), isNotEmpty);
    }
  });

  test('the draft file is not an asset of the app, only of debug builds', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, contains('- $reviewedRightsAssetPath'));
    expect(pubspec, isNot(contains('UNREVIEWED.json')));
    expect(pubspec, isNot(contains('- assets/content/\n')));
    expect(File(draftRightsAssetPath).existsSync(), isFalse);
    expect(File(draftFilePath).existsSync(), isTrue);
    for (final folder in ['main', 'profile']) {
      expect(
        Directory('android/app/src/$folder/assets').existsSync(),
        isFalse,
        reason: folder,
      );
    }
  });
}
