import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'no text of the app lets a line begin with the dot between two parts',
    () {
      expect([
        for (final file in Directory('lib').listSync(recursive: true))
          if (file is File &&
              (file.path.endsWith('.dart') || file.path.endsWith('.arb')))
            for (final line in file.readAsLinesSync())
              if (!line.trimLeft().startsWith('//') && line.contains(' ·'))
                '${file.path}: ${line.trim()}',
      ], isEmpty);
    },
  );

  test('no time of the app lets AM or PM go to the next line', () {
    expect([
      for (final file in Directory('lib').listSync(recursive: true))
        if (file is File && file.path.endsWith('.dart'))
          for (final line in file.readAsLinesSync())
            if (line.contains('mm a')) '${file.path}: ${line.trim()}',
    ], isEmpty);
  });
}
