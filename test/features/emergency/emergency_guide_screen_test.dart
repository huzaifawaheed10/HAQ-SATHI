import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/widgets/entry_header.dart';
import 'package:haqsathi/features/emergency/presentation/emergency_guide_screen.dart';
import 'package:haqsathi/features/profile/data/supabase_citizen_profile_repository.dart';
import 'package:haqsathi/features/profile/domain/citizen_profile.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/feature_test_harness.dart';
import '../../support/profile_fakes.dart';

void main() {
  late FakeCitizenSession auth;
  late FakeProfiles profiles;

  setUp(() {
    auth = FakeCitizenSession();
    profiles = FakeProfiles();
  });
  tearDown(() => auth.events.close());

  Future<void> start(WidgetTester tester) => pumpFeature(
    tester,
    screen: const EmergencyGuideScreen(),
    overrides: [
      ...signedInOverrides(auth),
      citizenProfileRepositoryProvider.overrideWithValue(profiles),
    ],
  );

  testWidgets('the steps appear once, with the draft banner and its note', (
    tester,
  ) async {
    await start(tester);

    expect(find.text('Draft, not yet legally reviewed'), findsOneWidget);
    expect(
      find.text('Urdu steps will be available after legal review.'),
      findsOneWidget,
    );
    expect(find.text('Immediate Steps (Stay Calm)'), findsOneWidget);
    expect(
      find.text("• Ask for the officer's name, rank and police station."),
      findsOneWidget,
    );
    expect(find.text('Keep a record'), findsOneWidget);
    expect(find.text('What to do now'), findsNothing);
    expect(find.byType(CheckboxListTile), findsNothing);
    expect(find.textContaining('Stay calm'), findsNothing);
  });

  testWidgets('loading the emergency contact shows progress', (tester) async {
    profiles.pendingLoad = Completer<CitizenProfile>();
    await start(tester);

    expect(find.byType(LinearProgressIndicator), findsOneWidget);
  });

  testWidgets('a failed contact load shows a retryable message', (
    tester,
  ) async {
    profiles.loadError = StateError('network');
    await start(tester);

    expect(
      find.text('Your emergency contact could not be loaded. Try again.'),
      findsOneWidget,
    );
    expect(find.widgetWithText(OutlinedButton, 'Try again'), findsOneWidget);
  });

  testWidgets('Try again loads the saved contact once more', (tester) async {
    profiles.loadError = StateError('network');
    await start(tester);
    final failedLoads = profiles.loads.length;
    expect(failedLoads, greaterThan(0));

    profiles.loadError = null;
    await tapText(tester, 'Try again');

    expect(profiles.loads.length, failedLoads + 1);
    expect(find.text('Emergency contact: 000-222'), findsOneWidget);
    expect(
      find.text('Your emergency contact could not be loaded. Try again.'),
      findsNothing,
    );
    expect(find.text('Try again'), findsNothing);
  });

  testWidgets('offline, the steps and helplines still show', (tester) async {
    // With no connection the saved contact cannot be read from the server.
    profiles.loadError = const SocketException('Network is unreachable');
    await start(tester);

    expect(find.text('Immediate Steps (Stay Calm)'), findsOneWidget);
    expect(
      find.text("• Ask for the officer's name, rank and police station."),
      findsOneWidget,
    );
    expect(find.text('Keep a record'), findsOneWidget);
    expect(find.text('Ministry of Human Rights: 1099'), findsOneWidget);
    expect(find.text('Police Madadgar: 15'), findsOneWidget);
    expect(
      find.text('If you are in danger, call for help first.'),
      findsOneWidget,
    );
    expect(
      find.text('Your emergency contact could not be loaded. Try again.'),
      findsOneWidget,
    );
    expect(find.text('Open Pre-Filled SMS'), findsNothing);
  });

  testWidgets('no saved contact asks the user to add one', (tester) async {
    profiles.first = const CitizenProfile(displayName: 'Citizen');
    await start(tester);

    expect(
      find.text('Add an emergency contact in your profile first.'),
      findsOneWidget,
    );
    expect(find.text('Open Pre-Filled SMS'), findsNothing);
  });

  testWidgets('a saved contact shows the red SMS action', (tester) async {
    await start(tester);

    expect(find.text('Emergency contact: 000-222'), findsOneWidget);
    final button = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Open Pre-Filled SMS'),
    );
    expect(button.style?.backgroundColor?.resolve({}), HaqPalette.urgentRed);
  });

  testWidgets('helpline numbers are labelled as not yet verified', (
    tester,
  ) async {
    await start(tester);

    expect(
      find.text('These numbers are not yet verified against official sources.'),
      findsOneWidget,
    );
    expect(find.text('Police Madadgar: 15'), findsOneWidget);
  });
}
