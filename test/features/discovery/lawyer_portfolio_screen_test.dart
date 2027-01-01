import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/router/route_access.dart';
import 'package:haqsathi/core/platform/external_app.dart';
import 'package:haqsathi/features/discovery/data/supabase_lawyer_directory_repository.dart';
import 'package:haqsathi/features/discovery/domain/lawyer_directory.dart';
import 'package:haqsathi/features/safety/data/safety_repository.dart';
import 'package:haqsathi/features/safety/domain/safety.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/app_harness.dart';
import '../../support/fake_directory.dart';

final class _Safety implements SafetyRepository {
  final targets = <SafetyTarget>[];

  @override
  Future<void> block(String owner, SafetyTarget target) async =>
      targets.add(target);

  @override
  Never noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

/// Screen 17.
void main() {
  late FakeDirectory directory;
  late List<Uri> opened;

  setUp(() {
    opened = [];
    directory =
        FakeDirectory([
            fakeLawyer(
              'One',
              pin: (latitude: 1, longitude: 2),
              languages: ['ps', 'xx'],
            ),
          ])
          ..portfolio = (lawyer) => LawyerPortfolio(
            summary: lawyer,
            bio: 'Synthetic biography',
            education: 'Synthetic education',
            officeAddress: 'Synthetic office',
            officeHours: '10-5',
          );
  });

  Future<RunningApp> open(
    WidgetTester tester, {
    String id = 'One',
    List<Override> more = const [],
  }) async {
    final app = await pumpApp(
      tester,
      overrides: [
        lawyerDirectoryRepositoryProvider.overrideWithValue(directory),
        lawyerPortfolioRepositoryProvider.overrideWithValue(directory),
        externalAppProvider.overrideWithValue((uri) async {
          opened.add(uri);
          return false;
        }),
        ...more,
      ],
    );
    await app.go('$lawyerDirectoryPath/$id');
    return app;
  }

  testWidgets('has the parts of the design in its order', (tester) async {
    directory
      ..lawyers = [
        fakeLawyer(
          'One',
          free: true,
          pin: (latitude: 34.018, longitude: 71.578),
          categories: [criminal, tax],
          courts: ['District Courts', 'High Court'],
          cases: 31,
        ),
      ]
      ..portfolio = (lawyer) => LawyerPortfolio(
        summary: lawyer,
        bio: 'Synthetic biography',
        education: 'Synthetic education',
        caseHighlights: 'First highlight\n\nSecond highlight',
        officeAddress: 'Synthetic office',
        officeHours: '10-5',
      );
    final app = await open(tester);
    var last = double.negativeInfinity;
    for (final part in [
      find.text('Advocate Profile'),
      find.text('Adv. One'),
      find.text('Criminal\u00A0· Peshawar'),
      find.text('Available'),
      find.text('Experience'),
      find.text('Cases handled'),
      find.text('Consultation'),
      find.text('About'),
      find.text('Synthetic biography'),
      find.text('Practice areas'),
      find.text('Criminal'),
      find.text('Courts & languages'),
      find.text('District Courts'),
      find.text('Education'),
      find.text('Synthetic education'),
      find.text('Case highlights'),
      find.text('First highlight'),
      find.text('Second highlight'),
      find.text('Office'),
      find.text('Synthetic office'),
      find.text('Get Directions'),
      find.textContaining('The phone number appears after'),
      find.text('Send Request'),
    ]) {
      expect(part, findsOneWidget, reason: '$part');
      final top = tester.getTopLeft(part).dy;
      expect(top, greaterThan(last), reason: '$part');
      last = top;
    }
    for (final beside in [
      'Verified',
      'Takes free cases',
      '8 yrs',
      '31',
      'Rs.\u00A01,000',
      'Tax',
      'High Court',
      'Urdu',
      'Pashto',
      'Report',
    ]) {
      expect(find.text(beside), findsOneWidget, reason: beside);
    }
    expect(find.byType(BackButton), findsNothing);
    expect(find.text('Back'), findsNothing);

    await app.tapText('Report');
    expect(app.path, '$lawyerDirectoryPath/One/report');
  });

  testWidgets('says how far away it is once the place is known', (
    tester,
  ) async {
    directory.lawyers = [
      fakeLawyer('One', pin: (latitude: 34.018, longitude: 71.578)),
    ];
    final app = await open(tester);
    expect(find.textContaining(' km'), findsNothing);
    await app.go(nearbyLawyersPath);
    await app.tapText('Near Me (GPS)');
    await app.tapText('Profile');
    expect(find.text('Criminal\u00A0· Peshawar'), findsOneWidget);
    expect(find.text('1.1 km'), findsOneWidget);
  });

  testWidgets('a lawyer who takes no requests gets none', (tester) async {
    directory.lawyers = [fakeLawyer('One', available: false, fee: 0)];
    await open(tester);
    expect(find.text('Not accepting requests'), findsOneWidget);
    expect(find.text('Free'), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Send Request'),
          )
          .onPressed,
      isNull,
    );
  });

  testWidgets('blocks from the menu', (tester) async {
    final safety = _Safety();
    final app = await open(
      tester,
      more: [safetyRepositoryProvider.overrideWithValue(safety)],
    );
    expect(find.text('Block'), findsNothing);
    await app.tapMenu('Block');
    await app.tap(find.widgetWithText(FilledButton, 'Block this person'));
    expect((safety.targets.single as LawyerTarget).id, 'One');
    expect(app.path, lawyerDirectoryPath);
  });

  testWidgets('opens by the id, and says when no map app is there', (
    tester,
  ) async {
    final app = await open(tester);
    expect(directory.portfolios, ['One']);
    expect(find.text('Adv. One'), findsOneWidget);
    expect(find.text('Verified'), findsOneWidget);
    await app.tapText('Get Directions');
    expect(opened.single.toString(), 'geo:1.0,2.0?q=1.0,2.0');
    expect(find.text('No map app could open this office pin.'), findsOneWidget);
  });

  testWidgets('names the languages, and keeps a code it does not know', (
    tester,
  ) async {
    final app = await open(tester);
    expect(find.text('Pashto'), findsOneWidget);
    expect(find.text('xx'), findsOneWidget);
    await app.chooseLanguage('ur');
    expect(find.text('پشتو'), findsOneWidget);
    expect(find.text('ps'), findsNothing);
  });

  testWidgets('a failed load can be tried again, a lawyer can be gone', (
    tester,
  ) async {
    directory.portfolioError = StateError('private');
    final app = await open(tester, id: 'Gone');
    expect(find.textContaining('could not be loaded'), findsOneWidget);
    expect(find.textContaining('private'), findsNothing);
    directory.portfolioError = null;
    await app.tapText('Try again');
    expect(find.textContaining('no longer available'), findsOneWidget);
    expect(find.text('Verified'), findsNothing);
  });

  testWidgets('an English biography keeps its direction in Urdu', (
    tester,
  ) async {
    final app = await open(tester);
    await app.chooseLanguage('ur');
    expect(
      tester.widget<Text>(find.text('Synthetic biography')).textDirection,
      TextDirection.ltr,
    );
  });
}
