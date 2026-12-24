import 'package:flutter_test/flutter_test.dart';

/// Everything a screen reader reads on the screen, in its order. Android reads
/// the value of a node before its label.
String readingOrder(WidgetTester tester) => tester.semantics
    .simulatedAccessibilityTraversal()
    .expand((node) => [node.value, node.label])
    .where((text) => text.isNotEmpty)
    .join('\n');

/// Expects that all of [parts] are read, each once and in this order.
void expectReadInOrder(WidgetTester tester, List<String> parts) {
  final read = readingOrder(tester);
  final places = [for (final part in parts) read.indexOf(part)];
  expect(places, isNot(contains(-1)), reason: read);
  expect(places, [...places]..sort(), reason: read);
  for (final part in parts) {
    expect(part.allMatches(read), hasLength(1), reason: '$part in\n$read');
  }
}
