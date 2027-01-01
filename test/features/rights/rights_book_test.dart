import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/connectivity/connectivity_status.dart';
import 'package:haqsathi/app/widgets/haq_spine.dart';
import 'package:haqsathi/core/theme/haq_icons.dart';
import 'package:haqsathi/features/rights/data/bundled_rights_content_repository.dart';
import 'package:haqsathi/features/rights/data/phone_read_aloud.dart';
import 'package:haqsathi/features/rights/data/question_repository.dart';
import 'package:haqsathi/features/rights/domain/rights_article.dart';
import 'package:haqsathi/features/rights/presentation/ask_rights_screen.dart';
import 'package:haqsathi/features/rights/presentation/bookshelf.dart';
import 'package:haqsathi/features/rights/presentation/rights_book.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/app_fonts.dart';
import '../../support/fake_questions.dart';
import '../../support/feature_test_harness.dart';
import '../../support/profile_fakes.dart';
import 'ask_rights_screen_test.dart' show FakeReader, FakeRights;

const _short = RightsArticle(
  no: '10',
  title: 'Safeguards on arrest and detention',
  category: 'police',
  keywords: ['arrest'],
  simpleEn: 'You must be told why you are arrested.',
  simpleUr: 'گرفتاری پر آپ کو وجہ بتانا لازمی ہے۔',
);

final _long = RightsArticle(
  no: '24',
  title: 'Protection of property',
  category: 'property',
  keywords: const ['land'],
  simpleEn: [for (var i = 1; i <= 14; i++) 'Sentence number $i says something.']
      .join(' '),
  simpleUr: [for (var i = 1; i <= 9; i++) 'یہ جملہ نمبر $i ہے۔'].join(' '),
);

/// The book of page 07: how it comes out of the shelf, opens and is read.
void main() {
  setUpAll(loadAppFonts);
  late FakeCitizenSession auth;

  setUp(() => auth = FakeCitizenSession());
  tearDown(() => auth.events.close());

  Future<void> start(
    WidgetTester tester, {
    bool urdu = false,
    double letters = 1,
    double width = 390,
    bool still = false,
  }) async {
    tester.platformDispatcher.textScaleFactorTestValue = letters;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    if (still) {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
    }
    await pumpFeature(
      tester,
      screen: const AskRightsScreen(),
      locale: Locale(urdu ? 'ur' : 'en'),
      overrides: [
        ...signedInOverrides(auth),
        rightsContentRepositoryProvider.overrideWithValue(
          FakeRights()..items = [_short, _long],
        ),
        questionRepositoryProvider.overrideWithValue(FakeQuestions()),
        readAloudProvider.overrideWithValue(FakeReader()),
        onlineStatusProvider.overrideWith((ref) => Stream.value(true)),
      ],
    );
    tester.view.physicalSize = Size(width, 844);
    await settle(tester);
  }

  Finder spine(String no) => find.byWidgetPredicate(
    (widget) => widget is ShelfBook && widget.article.no == no,
  );

  Future<void> tapSpine(WidgetTester tester, String no) async {
    await tester.ensureVisible(spine(no));
    await tester.pump();
    await tester.tap(spine(no));
    await tester.pump();
    // The place of the book is known after a frame.
    await tester.pump();
  }

  Future<void> take(WidgetTester tester, String no) async {
    await tapSpine(tester, no);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 2));
  }

  final book = find.byType(RightsBook);

  /// What a reader sees of a text: its place after all turning.
  Rect seen(WidgetTester tester, Finder finder) {
    final box = tester.renderObject<RenderBox>(finder);
    return MatrixUtils.transformRect(
      box.getTransformTo(null),
      Offset.zero & box.size,
    );
  }

  /// The words on the two pages.
  List<String> words(WidgetTester tester) => [
    for (final text in tester.widgetList<Text>(
      find.descendant(of: book, matching: find.byType(Text)),
    ))
      text.data ?? '',
  ];

  group('a long article', () {
    testWidgets('is turned with the arrows, both languages together', (
      tester,
    ) async {
      await start(tester);
      await take(tester, '24');
      final pages = RegExp(r'^1 of (\d)$');
      final count = int.parse(
        pages
            .firstMatch(tester.widget<Text>(find.textContaining(pages)).data!)!
            .group(1)!,
      );
      expect(count, greaterThan(1));
      expect(find.text('Protection of property'), findsOneWidget);
      final height = tester.getSize(book).height;
      final read = <String>[];
      for (var page = 1; page <= count; page++) {
        expect(find.text('$page of $count'), findsOneWidget);
        read.addAll(words(tester));
        // Every opening of one article is equally high.
        expect(tester.getSize(book).height, height);
        final next = tester.widget<IconButton>(
          find.widgetWithIcon(IconButton, HaqIcons.forward),
        );
        expect(next.onPressed == null, page == count);
        if (page == count) break;
        await tester.ensureVisible(find.byTooltip('Next page'));
        await tester.tap(find.byTooltip('Next page'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 700));
        await tester.pump();
      }
      // The title stands on the first one only.
      expect(find.text('Protection of property'), findsNothing);
      // Nothing of the text is missing, and it is in its order.
      expect(
        read.where((part) => part.contains('Sentence')).join(' '),
        _long.simpleEn,
      );
      expect(
        read.where((part) => part.contains('جملہ')).join(' '),
        _long.simpleUr,
      );

      await tester.tap(find.byTooltip('Previous page'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));
      expect(find.text('${count - 1} of $count'), findsOneWidget);
    });

    testWidgets('is turned with a tap on the right page and with a swipe', (
      tester,
    ) async {
      await start(tester);
      await take(tester, '24');
      Future<void> wait() async {
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 700));
        await tester.pump();
      }

      final place = tester.getRect(book);
      await tester.tapAt(place.centerRight - const Offset(80, 0));
      await wait();
      expect(find.textContaining('2 of'), findsOneWidget);

      await tester.dragFrom(
        place.centerLeft + const Offset(80, 0),
        const Offset(90, 0),
      );
      await wait();
      expect(find.textContaining('1 of'), findsOneWidget);

      // There is nothing before the first page.
      await tester.dragFrom(
        place.centerLeft + const Offset(80, 0),
        const Offset(90, 0),
      );
      await wait();
      expect(find.textContaining('1 of'), findsOneWidget);

      await tester.dragFrom(
        place.centerRight - const Offset(80, 0),
        const Offset(-90, 0),
      );
      await wait();
      expect(find.textContaining('2 of'), findsOneWidget);

      // A tap on the left page is not one on the right page.
      await tester.tapAt(place.centerLeft + const Offset(80, 0));
      await wait();
      expect(find.textContaining('2 of'), findsOneWidget);
    });

    testWidgets('begins at its first page again', (tester) async {
      await start(tester);
      await take(tester, '24');
      await tester.ensureVisible(find.byTooltip('Next page'));
      await tester.tap(find.byTooltip('Next page'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await take(tester, '10');
      await take(tester, '24');
      expect(find.textContaining('1 of'), findsOneWidget);
    });
  });

  testWidgets('a short article has nothing to turn', (tester) async {
    await start(tester);
    await take(tester, '10');
    expect(find.byTooltip('Next page'), findsNothing);
    expect(find.textContaining('1 of'), findsNothing);
    // As high as in the design at least.
    expect(tester.getSize(book).height, greaterThanOrEqualTo(236));
    expect(tester.getSize(book).width, 390 - 12);
  });

  group('one page fills the book', () {
    for (final (name, letters, width) in [
      ('with large letters', 1.6, 390.0),
      ('on a narrow phone', 1.0, 320.0),
    ]) {
      testWidgets('$name, first in the language of the app', (tester) async {
        for (final urdu in [false, true]) {
          await start(tester, urdu: urdu, letters: letters, width: width);
          await take(tester, '10');
          final (first, second) = urdu
              ? (_short.simpleUr, _short.simpleEn)
              : (_short.simpleEn, _short.simpleUr);
          final shown = words(tester).join(' ');
          expect(shown, contains(first.split(' ').first));
          expect(find.text(second), findsNothing);
          // Nearly as wide as the book.
          expect(
            tester
                .getSize(
                  find.descendant(of: book, matching: find.byType(Text)).last,
                )
                .width,
            greaterThan(tester.getSize(book).width * .6),
          );
          // The other language is on the pages after it.
          final next = find.byTooltip(urdu ? 'اگلا صفحہ' : 'Next page');
          for (var i = 0; i < 12; i++) {
            if (words(tester).join().contains(second.split(' ').last)) break;
            await tester.ensureVisible(next);
            await tester.tap(next);
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 700));
            await tester.pump();
          }
          expect(words(tester).join(), contains(second.split(' ').last));
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox());
        }
      });

      testWidgets('$name, with room between its letters and its edge', (
        tester,
      ) async {
        for (final urdu in [false, true]) {
          await start(tester, urdu: urdu, letters: letters, width: width);
          await take(tester, '10');
          final open = tester.getRect(book);
          final texts = find.descendant(of: book, matching: find.byType(Text));
          for (var i = 0; i < texts.evaluate().length; i++) {
            final text = tester.getRect(texts.at(i));
            expect(text.left - open.left, greaterThan(10));
            // The paper ends 20 dp before the cover does.
            expect(open.right - 20 - text.right, greaterThan(8));
          }
          await tester.pumpWidget(const SizedBox());
        }
      });
    }
  });

  group('the book', () {
    testWidgets('comes from its place on the shelf and grows', (tester) async {
      await start(tester);
      await tapSpine(tester, '10');
      final cover = find.byKey(RightsBook.cover);
      // At its place on the shelf, small and seen from its edge.
      final small = seen(tester, cover);
      expect(
        (small.center - tester.getCenter(spine('10'))).distance,
        lessThan(3),
      );
      expect(small.height, lessThan(190));
      expect(small.width, lessThan(60));
      expect(find.descendant(of: cover, matching: find.text('10')), findsOne);

      await tester.pump(const Duration(milliseconds: 720));
      // It lies on the sheet with its cover to the reader.
      final large = seen(tester, cover);
      expect(large.width, moreOrLessEquals(378 / 2, epsilon: 2));
      expect(large.center.dy, greaterThan(tester.getRect(spine('10')).bottom));

      await tester.pump(const Duration(milliseconds: 900));
      // Now it is open, and the text can be read.
      expect(cover, findsNothing);
      expect(
        seen(tester, find.text(_short.simpleEn)).left,
        moreOrLessEquals(6 + 29, epsilon: 1),
      );
    });

    testWidgets('scrolls the page until the shelf is at the top', (
      tester,
    ) async {
      await start(tester);
      tester.view.physicalSize = const Size(390, 600);
      await settle(tester);
      expect(tester.getRect(spine('10')).top, greaterThan(300));
      await tester.tapAt(tester.getTopLeft(spine('10')) + const Offset(24, 40));
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      expect(tester.getRect(spine('10')).top, moreOrLessEquals(30, epsilon: 1));
    });

    testWidgets('goes back before another one comes', (tester) async {
      await start(tester);
      await take(tester, '10');
      await tapSpine(tester, '24');
      expect(tester.widget<RightsBook>(book).article.no, '10');
      await tester.pump(const Duration(milliseconds: 240));
      await tester.pump();
      expect(tester.widget<RightsBook>(book).article.no, '24');
      await tester.pump(const Duration(seconds: 3));
    });

    testWidgets('is simply open when the phone removes animations', (
      tester,
    ) async {
      await start(tester, still: true);
      await tapSpine(tester, '10');
      expect(find.byKey(RightsBook.cover), findsNothing);
      expect(
        seen(tester, find.text(_short.simpleEn)).left,
        moreOrLessEquals(6 + 29, epsilon: 1),
      );
      // Nothing moves after that.
      final place = seen(tester, find.text(_short.simpleEn));
      await tester.pump(const Duration(seconds: 1));
      expect(seen(tester, find.text(_short.simpleEn)), place);

      await tapSpine(tester, '24');
      expect(tester.widget<RightsBook>(book).article.no, '24');
      await tester.ensureVisible(find.byTooltip('Next page'));
      await tester.pump();
      await tester.tap(find.byTooltip('Next page'));
      await tester.pump();
      await tester.pump();
      expect(find.textContaining('2 of'), findsOneWidget);
      expect(find.text('Protection of property'), findsNothing);
    });

    testWidgets('that fits looks out of the shelf while somebody types', (
      tester,
    ) async {
      await start(tester);
      bool raised(String no) => tester.widget<ShelfBook>(spine(no)).raised;
      expect(raised('24'), isFalse);
      final low = tester.getTopLeft(
        find.descendant(of: spine('24'), matching: find.byType(HaqSpine)),
      );
      await tester.enterText(find.byType(TextField), 'my land');
      await tester.pump(const Duration(milliseconds: 500));
      expect(raised('24'), isTrue);
      expect(raised('10'), isFalse);
      expect(book, findsNothing);
      await tester.pump(const Duration(milliseconds: 500));
      final high = tester.getTopLeft(
        find.descendant(of: spine('24'), matching: find.byType(HaqSpine)),
      );
      expect((low - high).dy.abs(), greaterThan(13));

      await tester.enterText(find.byType(TextField), 'my');
      await tester.pump(const Duration(milliseconds: 500));
      expect(raised('24'), isFalse);
    });
  });

  testWidgets('a screen reader hears each book as a button', (tester) async {
    final semantics = tester.ensureSemantics();
    await start(tester);
    expect(
      tester.getSemantics(
        find.bySemanticsLabel('Article 10, Safeguards on arrest and detention'),
      ),
      matchesSemantics(
        label: 'Article 10, Safeguards on arrest and detention',
        isButton: true,
        hasTapAction: true,
        hasSelectedState: true,
        isFocusable: true,
        hasFocusAction: true,
      ),
    );
    // Large enough for a finger.
    expect(tester.getSize(spine('10')).width, greaterThanOrEqualTo(48));
    semantics.dispose();
  });

  testWidgets(
    'in Urdu the shelf begins at the right and the book is the same',
    (tester) async {
      await start(tester, urdu: true);
      expect(
        tester.getCenter(spine('10')).dx,
        greaterThan(tester.getCenter(spine('24')).dx),
      );

      await tapSpine(tester, '10');
      expect(
        (seen(tester, find.byKey(RightsBook.cover)).center -
                tester.getCenter(spine('10')))
            .distance,
        lessThan(3),
      );
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 2));
      expect(
        seen(tester, find.text(_short.simpleEn)).left,
        moreOrLessEquals(6 + 29, epsilon: 1),
      );
    },
  );
}
