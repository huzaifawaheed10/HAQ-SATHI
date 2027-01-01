import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/widgets/beside_or_below.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/app_fonts.dart';

void main() {
  setUpAll(loadAppFonts);

  const style = TextStyle(fontFamily: 'Inter', fontSize: 16, height: 1.5);

  /// Shows [start] and [end] in a row of [width].
  Future<({Rect start, Rect end})> show(
    WidgetTester tester,
    String start,
    String end, {
    required double width,
    TextDirection direction = TextDirection.ltr,
    bool shares = false,
    bool atEnd = false,
    bool high = false,
    double least = 0,
  }) async {
    final row = BesideOrBelow(
      shares: shares,
      atEnd: atEnd,
      start: Text(start, key: const Key('start'), style: style),
      end: Text(end, key: const Key('end'), style: style),
    );
    await tester.pumpWidget(
      Directionality(
        textDirection: direction,
        child: Align(
          alignment: Alignment.topLeft,
          child: ConstrainedBox(
            constraints: BoxConstraints.tightFor(width: width)
                .copyWith(minHeight: least),
            child: high ? IntrinsicHeight(child: row) : row,
          ),
        ),
      ),
    );
    return (
      start: tester.getRect(find.byKey(const Key('start'))),
      end: tester.getRect(find.byKey(const Key('end'))),
    );
  }

  testWidgets('both stand in one row, the second one at its end', (
    tester,
  ) async {
    final at = await show(tester, 'Purpose', 'Consultation', width: 300);
    expect(at.start.left, 0);
    expect(at.end.right, 300);
    expect(at.start.top, at.end.top);
  });

  testWidgets('in Urdu the row begins on the right', (tester) async {
    final at = await show(
      tester,
      'Purpose',
      'Consultation',
      width: 300,
      direction: TextDirection.rtl,
    );
    expect(at.start.right, 300);
    expect(at.end.left, 0);
  });

  testWidgets('both stand in the middle of a row that is higher', (
    tester,
  ) async {
    final at = await show(
      tester,
      'Purpose',
      'Consultation',
      width: 300,
      least: 48,
    );
    expect(at.start.center.dy, 24);
    expect(at.end.center.dy, 24);
  });

  testWidgets('the first one takes a second line beside the other', (
    tester,
  ) async {
    final at = await show(
      tester,
      'Adv. Synthetic Mahmood Khan',
      'Accepted',
      width: 240,
    );
    expect(at.start.height, 48);
    expect(at.end.right, 240);
    expect(at.end.center.dy, at.start.center.dy);
  });

  testWidgets('the second one goes below before a word is broken', (
    tester,
  ) async {
    final at = await show(
      tester,
      'Synthetic Afridi',
      'Yesterday · 12:10 AM',
      width: 200,
    );
    expect(at.start.height, 24);
    expect(at.end.top, greaterThan(at.start.bottom));
    expect(at.end.left, 0);
  });

  // Beside a date, each line of a title would have one or two words.
  testWidgets('the second one goes below before it takes more than half', (
    tester,
  ) async {
    final at = await show(
      tester,
      'Two shops: shared property case',
      '9 January 2027, 9:59 PM',
      width: 286,
    );
    expect(at.end.top, greaterThanOrEqualTo(at.start.bottom));
    expect(at.start.height, lessThanOrEqualTo(48));
  });

  testWidgets('below, a value stays at the end of the row', (tester) async {
    final at = await show(
      tester,
      'Emergency contact',
      '0300-0000001',
      width: 170,
      shares: true,
      atEnd: true,
    );
    expect(at.end.top, greaterThan(at.start.bottom));
    expect(at.end.right, 170);
    expect(at.end.height, 24);
  });

  testWidgets('a long value takes more lines and leaves the name its own', (
    tester,
  ) async {
    final at = await show(
      tester,
      'Education',
      'LLB, Synthetic Law College, 2012, Islamabad Bar Council',
      width: 300,
      shares: true,
    );
    expect(at.start.height, 24);
    expect(at.end.height, 72);
    expect(at.end.left, greaterThan(at.start.right));
    expect(at.end.right, 300);
  });

  testWidgets('it can say how high it will be', (tester) async {
    final at = await show(
      tester,
      'Synthetic Afridi',
      'Yesterday · 12:10 AM',
      width: 200,
      high: true,
    );
    expect(at.end.bottom, tester.getSize(find.byType(BesideOrBelow)).height);
  });

  group('columns of the same width', () {
    Future<List<Rect>> columns(
      WidgetTester tester,
      List<String> labels, {
      required double width,
      TextDirection direction = TextDirection.ltr,
    }) async {
      await tester.pumpWidget(
        Directionality(
          textDirection: direction,
          child: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: width,
              child: EqualColumns(
                gap: 10,
                children: [
                  for (final label in labels)
                    OutlinedButton(
                      style: const ButtonStyle(
                        padding: WidgetStatePropertyAll(
                          EdgeInsets.symmetric(horizontal: 15),
                        ),
                      ),
                      onPressed: () {},
                      child: Text(label, style: style),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
      return [
        for (final label in labels)
          tester.getRect(find.widgetWithText(OutlinedButton, label)),
      ];
    }

    testWidgets('stand side by side', (tester) async {
      final [call, write] = await columns(tester, [
        'Call',
        'WhatsApp',
      ], width: 250);
      expect(call, Rect.fromLTWH(0, 0, 120, call.height));
      expect(write, Rect.fromLTWH(130, 0, 120, call.height));
    });

    testWidgets('begin on the right in Urdu', (tester) async {
      final [call, write] = await columns(
        tester,
        ['Call', 'WhatsApp'],
        width: 250,
        direction: TextDirection.rtl,
      );
      expect(call.right, 250);
      expect(write.left, 0);
    });

    testWidgets('go below each other before a word is broken', (tester) async {
      final [call, write] = await columns(tester, [
        'Call',
        'WhatsApp',
      ], width: 190);
      expect([call.left, call.width], [0, 190]);
      expect([write.left, write.width], [0, 190]);
      expect(write.top, call.bottom + 10);
    });
  });
}
