import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/widgets/entry_header.dart';
import 'package:haqsathi/app/widgets/haq_parts.dart';
import 'package:haqsathi/core/theme/haq_icons.dart';
import 'package:haqsathi/core/theme/haq_key.dart';
import 'package:haqsathi/core/theme/haq_well.dart';
import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/design_frames.dart';

/// The sizes and places that design/haqsathi-3d-design.html gives its pages,
/// measured on the pages of the app. The design is 390 dp wide.
void main() {
  setUpAll(loadAppFonts);

  Future<void> show(
    WidgetTester tester,
    String number, {
    bool dark = false,
    double width = 390,
    double scale = 1,
    Locale locale = const Locale('en'),
  }) async {
    // The screen before it, with its data, is gone.
    await tester.pumpWidget(const SizedBox());
    await [...designFrames, ...otherViews]
        .firstWhere((frame) => '${frame.name} '.startsWith('$number '))
        .pump(tester, locale: locale, dark: dark);
    // The whole page, so that every part of it is built.
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = Size(width, 3200);
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }

  HaqPalette palette(WidgetTester tester) =>
      HaqPalette.of(tester.element(find.byType(Scaffold).first));

  /// The style of [words] with everything that it takes from around it.
  TextStyle styleOf(WidgetTester tester, Finder words) => tester
      .widget<RichText>(
        find.descendant(
          of: words.first,
          matching: find.byType(RichText),
          matchRoot: true,
        ),
      )
      .text
      .style!;

  /// The style of what is typed in [field].
  TextStyle typedIn(WidgetTester tester, Finder field) => tester
      .widget<EditableText>(
        find.descendant(of: field, matching: find.byType(EditableText)),
      )
      .style;

  /// How many lines [words] take.
  int lines(WidgetTester tester, Finder words) {
    final text = tester.renderObject<RenderParagraph>(
      find.descendant(
        of: words.first,
        matching: find.byType(RichText),
        matchRoot: true,
      ),
    );
    return text
        .getBoxesForSelection(
          TextSelection(
            baseOffset: 0,
            extentOffset: text.text.toPlainText().length,
          ),
        )
        .map((box) => box.bottom.round())
        .toSet()
        .length;
  }

  /// Where the sheet starts, from the top.
  double sheet(WidgetTester tester) =>
      tester.widget<PageField>(find.byType(PageField)).head.sheetAt;

  /// The field to type in under its [label].
  Finder field(String label) => find.descendant(
    of: find.byWidgetPredicate((w) => w is LabeledField && w.label == label),
    matching: find.byType(InputDecorator),
  );

  // The page, its title, the size of it and its middle.
  for (final (screen, title, size, middle) in [
    ('S04', 'My Cases', 26, 36),
    ('S05', 'Earnings', 26, 36),
    ('S06', 'Profile', 26, 36),
    ('S09', 'Nearby Lawyers', 23, 38),
    ('S10', 'My Cases & History', 25, 38),
    ('S11', 'Admin Console', 26, 36),
    ('S12', 'Verify Advocate', 20, 36),
    ('S13', 'Reports & Content', 24, 36),
    // The name of the city leaves a little less than its 27.
    ('S14', 'Find a Lawyer', 26.5, 38),
    ('S15', 'Filter By', 26, 36),
    ('S16', 'My Profile', 26, 36),
    // Smaller than its 23: the app has a menu here that the design leaves out.
    ('S17', 'Advocate Profile', 21.5, 38),
    ('S18', 'Send Request', 26, 38),
    ('S20', 'Report Lawyer', 26, 38),
  ]) {
    testWidgets('$screen: the title', (tester) async {
      await show(tester, screen);
      final words = find.descendant(
        of: find.byType(FieldRow),
        matching: find.text(title),
      );
      expect(styleOf(tester, words).fontSize, size);
      expect(tester.getCenter(words).dy, closeTo(middle, 1));
    });
  }

  testWidgets('the row of the title is as high with other things in it', (
    tester,
  ) async {
    await show(tester, 'S01');
    expect(
      tester.getCenter(find.byType(EntryLanguagePill)).dy,
      closeTo(35, 1.5),
    );
    await show(tester, 'S03');
    expect(tester.getCenter(find.text('Verified Advocate')).dy, closeTo(36, 1));
    await show(tester, 'S08');
    expect(tester.getCenter(find.byType(EntryLanguagePill)).dy, closeTo(38, 3));
  });

  testWidgets('nothing red stands on green', (tester) async {
    for (final screen in ['S07', 'S13', 'S20']) {
      await show(tester, screen);
      expect(
        tester
            .widget<OnField>(find.byType(OnField, skipOffstage: false).first)
            .tone,
        isNot(FieldTone.green),
        reason: screen,
      );
    }
  });

  testWidgets('the three dots have the colour of the title beside them', (
    tester,
  ) async {
    for (final screen in ['S06', 'S11', 'S13']) {
      await show(tester, screen);
      final dots = find.descendant(
        of: find.byType(FieldRow),
        matching: find.byIcon(HaqIcons.dots),
      );
      expect(
        styleOf(tester, dots).color,
        screen == 'S13' ? palette(tester).ink : Colors.white,
        reason: screen,
      );
    }
  });

  testWidgets('a field to type in', (tester) async {
    await show(tester, 'S16');
    final phone = field('Emergency contact (used by Family Alert)');
    expect(tester.getSize(phone).height, closeTo(50, 1));
    final words = typedIn(tester, phone);
    expect(words.fontSize, 16);
    expect(words.fontWeight, FontWeight.w500);
    // One to choose from looks the same.
    expect(tester.getSize(field('My city')).height, closeTo(50, 1));
  });

  testWidgets('what is typed begins where the design has it', (tester) async {
    double inside(Finder field) =>
        tester
            .getTopLeft(
              find.descendant(of: field, matching: find.byType(EditableText)),
            )
            .dx -
        tester.getTopLeft(field).dx;
    await show(tester, 'S16');
    expect(inside(field('Emergency contact (used by Family Alert)')), 15);
    final city = field('My city');
    expect(
      tester
              .getTopLeft(
                find.descendant(of: city, matching: find.text('Peshawar')),
              )
              .dx -
          tester.getTopLeft(city).dx,
      15,
    );
    await show(tester, 'S07');
    expect(inside(find.byType(InputDecorator)), 15);
    // Behind a sign: 15 dp, the sign, and 8 or 9 dp.
    await show(tester, 'S14');
    expect(inside(find.byType(InputDecorator)), 14 + 21 + 9);
    await show(tester, 'S01');
    expect(inside(field('Full name')), 15 + 21 + 8);
    final phone = field('Phone number');
    expect(
      inside(phone),
      closeTo(15 + tester.getSize(find.text('+92')).width + 8, .5),
    );
  });

  testWidgets('S01: the fields and the links', (tester) async {
    await show(tester, 'S01');
    final name = field('Full name');
    expect(tester.getSize(name).height, closeTo(54, 1));
    final typed = typedIn(tester, name);
    expect((typed.fontSize, typed.fontWeight), (17, FontWeight.w600));
    for (final link in ['Sign in', 'terms', 'privacy policy']) {
      final span = [
        for (final text in tester.widgetList<RichText>(find.byType(RichText)))
          ...spansOf(text.text),
      ].firstWhere((span) => span.text == link);
      expect(span.style!.decoration, TextDecoration.underline, reason: link);
    }
  });

  testWidgets('S14: the search, the areas and the plates', (tester) async {
    await show(tester, 'S14');
    final search = find.byType(TextField);
    expect(tester.getSize(search).height, closeTo(48, 1));
    expect(tester.getTopLeft(search).dy, closeTo(74, 1));
    // The names of the areas end 52 dp below the edge of the sheet.
    expect(sheet(tester), 244);
    expect(
      tester.getBottomLeft(find.text('Criminal').first).dy,
      closeTo(292, 1),
    );
    final plates = find.byType(HaqPlate);
    expect(tester.getSize(plates.at(0)), tester.getSize(plates.at(1)));
    expect(tester.getSize(plates.at(0)).height, closeTo(100, 8));
  });

  // On the phone of the owner, 360 dp wide, as in the design.
  for (final (screen, words, count) in [
    // The heading of the page, beside the object.
    ('S02', 'Before\nyou enter', 2),
    ('S11', '2 lawyers to review', 1),
    ('S23', 'Finding verified lawyers near you…', 2),
    // A button beside another one.
    ('S04', 'Move to Evidence', 1),
    ('S09', 'Send Request', 1),
    ('S13', 'Suspend Lawyer', 1),
    // Under a number.
    ('S11', 'Verified lawyers', 1),
    ('S11', 'Questions asked', 1),
    // In the button of a helpline.
    ('S08', 'Ministry of Human Rights', 2),
  ]) {
    testWidgets('$screen: "${words.replaceAll('\n', ' ')}" takes $count '
        'line(s) at 360', (tester) async {
      await show(tester, screen, width: 360);
      expect(lines(tester, find.text(words)), count);
    });
  }

  testWidgets('S23: the heading breaks where the design has it', (
    tester,
  ) async {
    for (final width in [360.0, 390.0]) {
      await show(tester, 'S23', width: width);
      final heading = find.text('Finding verified lawyers near you…');
      final text = tester.renderObject<RenderParagraph>(
        find.descendant(of: heading, matching: find.byType(RichText)),
      );
      final second = text.getBoxesForSelection(
        const TextSelection(baseOffset: 17, extentOffset: 24),
      );
      expect(second.single.top, greaterThan(10), reason: '"lawyers", $width');
    }
  });

  testWidgets('S03: the three lists to choose from are one row', (
    tester,
  ) async {
    Rect key(String label) => tester.getRect(
      find.ancestor(
        of: find.textContaining(label),
        matching: find.byType(OutlinedButton),
      ),
    );
    for (final width in [390.0, 360.0]) {
      await show(tester, 'S03', width: width);
      final all = [key('New ('), key('Accepted ('), key('Declined (')];
      expect(all.map((one) => one.top).toSet(), hasLength(1), reason: '$width');
      expect(all.last.right, lessThanOrEqualTo(width - 20), reason: '$width');
      for (final label in ['New (', 'Accepted (', 'Declined (']) {
        expect(
          tester.getRect(find.textContaining(label)).left - key(label).left,
          greaterThanOrEqualTo(10),
          reason: '$label $width',
        );
      }
    }
    // Where that is not enough, the words keep their room in two rows.
    await show(tester, 'S03', width: 320);
    expect(key('Declined (').top, greaterThan(key('New (').bottom));
    expect(
      tester.getRect(find.textContaining('New (')).left - key('New (').left,
      15,
    );
  });

  testWidgets('the letters of a button are as large as in the design', (
    tester,
  ) async {
    for (final (screen, label, letters, height) in [
      ('S04', 'Move to Evidence', 16.0, 50),
      ('S04', 'Mark Paid', 16.0, 50),
      ('S09', 'Send Request', 16.0, 50),
      ('S09', 'Profile', 15.5, 50),
      ('S09', 'Report', 15.5, 50),
      ('S13', 'Suspend Lawyer', 16.5, 52),
      ('S15', '10 km', 15.0, null),
      ('S15', '4.5+', 15.0, null),
      ('S15', 'Pashto', 15.0, null),
      ('S15', 'Property', 14.5, null),
      ('S16', 'Normal', 15.0, null),
      ('S18', 'Legal issue', 15.0, null),
      ('S19', 'Property', 14.5, null),
      ('S24', 'Karachi', 15.0, null),
    ]) {
      await show(tester, screen);
      final words = find.text(label).first;
      expect(styleOf(tester, words).fontSize, letters, reason: label);
      if (height != null) {
        final key = find.ancestor(
          of: words,
          matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
        );
        expect(tester.getSize(key.first).height, height, reason: label);
      }
    }
  });

  testWidgets('what a number counts stands in light letters below it', (
    tester,
  ) async {
    await show(tester, 'S21');
    final row = tester.getRect(find.byType(HaqNumbers));
    for (final (at, label) in ['New', 'Accepted', 'Declined'].indexed) {
      final words = find.descendant(
        of: find.byType(HaqNumbers),
        matching: find.text(label),
      );
      expect(styleOf(tester, words).fontWeight, FontWeight.w400);
      // The columns are equal where the words fit.
      expect(
        tester.getCenter(words).dx,
        closeTo(row.left + row.width * (at + .5) / 3, 1),
      );
    }
  });

  testWidgets('S05: a long amount does not touch the line beside it', (
    tester,
  ) async {
    for (final (width, scale) in [(360.0, 1.0), (390.0, 1.0), (360.0, 1.3)]) {
      await show(tester, 'S05', width: width, scale: scale);
      final row = tester.getRect(find.byType(HaqNumbers));
      Finder value(String part) => find.descendant(
        of: find.byType(HaqNumbers),
        matching: find.textContaining(part),
      );
      final amount = value('Rs.\u00A0');
      expect(
        tester.getRect(amount).right,
        lessThanOrEqualTo(row.left + row.width / 3 - 3),
        reason: '$width, $scale',
      );
      // All numbers of the row have the same size.
      for (final part in ['2 / 4', '1 case']) {
        expect(
          tester.getRect(value(part)).height,
          closeTo(tester.getRect(amount).height, .2),
          reason: '$part $width',
        );
      }
    }
  });

  testWidgets('S05: the money received gets smaller before it breaks', (
    tester,
  ) async {
    final amount = find.descendant(
      of: find.byType(PageField),
      matching: find.text('Rs.\u00A045,000'),
    );
    for (final (width, scale) in [(360.0, 1.3), (360.0, 2.0), (320.0, 1.0)]) {
      await show(tester, 'S05', width: width, scale: scale);
      expect(lines(tester, amount), 1, reason: '$width, $scale');
    }
    await show(tester, 'S05', width: 360);
    expect(styleOf(tester, amount).fontSize, 31);
  });

  testWidgets('S08: who answers stands in small letters', (tester) async {
    await show(tester, 'S08');
    expect(styleOf(tester, find.text('Ministry of Human Rights')).fontSize, 13);
    expect(styleOf(tester, find.text('Call 1099')).fontSize, 19);
  });

  testWidgets('S15: the cross stands a little before the edge', (tester) async {
    await show(tester, 'S15');
    final cross = find.descendant(
      of: find.byType(FieldRow),
      matching: find.byIcon(HaqIcons.close),
    );
    expect(tester.getCenter(cross).dx, 390 - 20 - 22);
    expect(
      tester.getSize(
        find.ancestor(of: cross, matching: find.byType(IconButton)),
      ),
      const Size(48, 48),
    );
  });

  testWidgets('S17: the lines with a point are as dark as in other lists', (
    tester,
  ) async {
    await show(tester, 'S17');
    final line = find.text('A second synthetic highlight.');
    expect(styleOf(tester, line).color, palette(tester).ink);
  });

  testWidgets('a voice note has a round button', (tester) async {
    await show(tester, 'S04');
    final play = find.ancestor(
      of: find.byIcon(HaqIcons.play),
      matching: find.byType(FilledButton),
    );
    final face = find.descendant(of: play, matching: find.byType(Material));
    expect(tester.getSize(face.first), const Size(46, 44));
    final shape = tester.widget<Material>(face.first).shape! as KeyShape;
    expect(shape.corner, greaterThanOrEqualTo(22));
  });

  testWidgets('S07: the red button and the question', (tester) async {
    await show(tester, 'S07');
    final red = find.ancestor(
      of: find.text('Police stopped or arrested someone?'),
      matching: find.byType(FilledButton),
    );
    expect(tester.getRect(red), const Rect.fromLTRB(20, 72, 370, 134));
    final question = find.byType(TextField);
    expect(typedIn(tester, question).fontSize, 15);
    final speak = tester.getRect(
      find.descendant(
        of: find.ancestor(
          of: find.byIcon(HaqIcons.mic),
          matching: find.byType(IconButton),
        ),
        matching: find.byType(Material),
      ),
    );
    final box = tester.getRect(
      find.descendant(of: question, matching: find.byType(InputDecorator)),
    );
    expect(speak.size, const Size(46, 41));
    expect(box.right - speak.right, closeTo(6, .6));
    expect(box.height, closeTo(54, 1));
  });

  for (final width in [360.0, 390.0]) {
    testWidgets('S07: the question is one line beside the lens, $width wide', (
      tester,
    ) async {
      await show(tester, 'S07');
      tester.view.physicalSize = Size(width, 3200);
      await tester.pump(const Duration(milliseconds: 300));
      final question = tester.renderObject<RenderBox>(
        find.text('What happened?'),
      );
      expect(question.size.height, lessThan(50));
      final lens = tester.getRect(
        find.byWidgetPredicate((w) => w is HaqPicture && w.name == 'lens'),
      );
      // Its glass begins a little inside the picture.
      expect(
        20 + question.getMaxIntrinsicWidth(double.infinity),
        lessThanOrEqualTo(lens.left),
      );
      expect(lens.width, greaterThan(90));
    });
  }

  testWidgets('S08: the title is one line, the steps are easy to read', (
    tester,
  ) async {
    await show(tester, 'S08');
    final title = find.descendant(
      of: find.byType(PageField),
      matching: find.text('Arrest Guide'),
    );
    expect(styleOf(tester, title).fontSize, 32);
    expect(tester.getSize(title).height, lessThan(40));
    final step = find.textContaining('Ask for the officer').first;
    expect(styleOf(tester, step).fontSize, 16);
    expect(styleOf(tester, step).fontWeight, FontWeight.w600);
  });

  testWidgets('S09: the two ways to sort and the first plate', (tester) async {
    await show(tester, 'S09');
    final keys = [
      for (final key in find.byType(HaqChoice).evaluate())
        tester.getRect(
          find
              .descendant(
                of: find.byWidget(key.widget),
                matching: find.byType(Material),
              )
              .first,
        ),
    ];
    expect(keys[0].top, closeTo(72, 1));
    expect(keys[1].top - keys[0].bottom, closeTo(12, 1));
    final plate = tester.getTopLeft(find.byType(HaqPlate).first).dy;
    expect(plate, closeTo(182 + 20, 2));
  });

  testWidgets('a part with three dots is not further from the others', (
    tester,
  ) async {
    await show(tester, 'S04');
    // The room above the first part is that of the page, not more.
    final title = find
        .descendant(
          of: find.byType(HaqSection).first,
          matching: find.byType(RichText),
        )
        .first;
    final field = tester.getRect(find.byType(PageField));
    expect(tester.getTopLeft(title).dy, closeTo(field.bottom, 2));
    // The lines below it are not further away than in a part without them.
    final end = tester.getBottomLeft(title).dy;
    final below = [
      for (final text in tester.elementList(
        find.descendant(
          of: find.byType(HaqSection).first,
          matching: find.byType(RichText),
        ),
      ))
        if (text.findRenderObject()! as RenderBox case final box)
          if (box.localToGlobal(Offset.zero).dy - end case final far
              when far >= 0)
            far,
    ];
    expect(below.reduce(math.min), lessThan(12));
  });

  testWidgets('S04: the button for a new case has a plus once', (tester) async {
    await show(tester, 'S04');
    final row = find.byType(FieldRow);
    expect(
      find.descendant(of: row, matching: find.text('New Case')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: row, matching: find.byIcon(HaqIcons.plus)),
      findsOneWidget,
    );
  });

  testWidgets('S12: the rows of the check list have one height', (
    tester,
  ) async {
    await show(tester, 'S12');
    // Two of them are answered by the app and cannot be tapped.
    final middles = [
      for (final row in [
        'License number provided',
        'Bar council listing found',
        'Courts and city match the profile',
        'Education details complete',
      ])
        tester.getCenter(find.text(row)).dy,
    ];
    expect(
      [for (var i = 1; i < 4; i++) middles[i] - middles[i - 1]],
      [48, 48, 48],
    );
  });

  testWidgets('S18: what to write and what happens next', (tester) async {
    await show(tester, 'S18');
    final question = find.byType(TextField);
    expect(tester.widget<TextField>(question).minLines, 3);
    final steps = [
      for (final coin in find.byType(HaqCoin).evaluate())
        if ((coin.widget as HaqCoin).number != null)
          tester.getCenter(find.byWidget(coin.widget)).dy,
    ];
    expect(steps, hasLength(3));
    expect(steps[1] - steps[0], closeTo(37, 1));
  });

  testWidgets('S22: what works, and a button that waits for the internet', (
    tester,
  ) async {
    for (final dark in [false, true]) {
      await show(tester, 'S22', dark: dark);
      final first = find.textContaining('Rights and the Emergency').first;
      expect(styleOf(tester, first).fontSize, 16);
      expect(styleOf(tester, first).fontWeight, FontWeight.w500);
      final button = find.widgetWithText(
        FilledButton,
        'Find a lawyer (needs internet)',
      );
      expect(tester.widget<FilledButton>(button).enabled, isFalse);
      expect(tester.getSize(button).height, closeTo(54, 1));
      final shape =
          tester
                  .widget<Material>(
                    find
                        .descendant(of: button, matching: find.byType(Material))
                        .first,
                  )
                  .shape!
              as KeyShape;
      expect(shape.look.top, palette(tester).off);
      expect(shape.look.depth, 0);
      expect(find.byIcon(HaqIcons.tick), findsWidgets);
    }
  });

  testWidgets('S13: what a suspension does is a list with brass dots', (
    tester,
  ) async {
    await show(tester, 'S13 suspend');
    final what = find.textContaining('The lawyer is removed from Find a');
    expect(
      find.ancestor(of: what, matching: find.byType(HaqBullets)),
      findsOneWidget,
    );
    expect(find.textContaining('•'), findsNothing);
  });

  testWidgets('S10: the note of the rating begins under its title', (
    tester,
  ) async {
    await show(tester, 'S10 rating');
    expect(
      tester.getTopLeft(find.textContaining('You can rate each lawyer')).dx,
      tester.getTopLeft(find.text('Rate this lawyer')).dx,
    );
  });

  testWidgets('S10: every part of the old page is there', (tester) async {
    await show(tester, 'S10');
    expect(find.text('Upcoming dates'), findsOneWidget);
  });

  testWidgets('every field is pressed into the paper', (tester) async {
    await show(tester, 'S19');
    final theme = Theme.of(tester.element(find.byType(Scaffold)));
    final border = theme.inputDecorationTheme.enabledBorder;
    expect(border, isA<WellBorder>());
    expect((border! as WellBorder).borderRadius, BorderRadius.circular(15));
  });
}

/// [text] and all texts in it.
Iterable<TextSpan> spansOf(InlineSpan text) sync* {
  if (text is! TextSpan) return;
  yield text;
  for (final child in text.children ?? const <InlineSpan>[]) {
    yield* spansOf(child);
  }
}
