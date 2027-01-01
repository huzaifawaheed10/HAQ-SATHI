import 'dart:typed_data';

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/widgets/haq_parts.dart';
import 'package:haqsathi/core/platform/voice.dart';
import 'package:haqsathi/features/cases/data/voice_note_repository.dart';
import 'package:haqsathi/features/cases/domain/voice_note.dart';
import 'package:haqsathi/features/cases/presentation/voice_note_row.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/app_fonts.dart';
import '../../support/fake_voice.dart';
import '../../support/feature_test_harness.dart';
import '../../support/profile_fakes.dart';

void main() {
  setUpAll(loadAppFonts);

  late FakeVoice voice;
  late FakeVoiceNotes notes;
  VoiceRecording? recording;

  setUp(() {
    voice = FakeVoice();
    notes = FakeVoiceNotes();
    recording = null;
  });

  Future<void> pump(WidgetTester tester, Widget child) => pumpFeature(
    tester,
    screen: Scaffold(body: child),
    overrides: [
      ...signedInOverrides(FakeCitizenSession()),
      phoneVoiceProvider.overrideWithValue(voice),
      voiceNoteRepositoryProvider.overrideWithValue(notes),
    ],
  );

  Future<void> pumpRecorder(WidgetTester tester) => pump(
    tester,
    StatefulBuilder(
      builder: (context, setState) => VoiceRecorderRow(
        recording: recording,
        onChanged: (now) => setState(() => recording = now),
      ),
    ),
  );

  Future<void> tap(WidgetTester tester, String tooltip) async {
    await tester.tap(find.byTooltip(tooltip));
    await settle(tester);
  }

  testWidgets('records, plays and removes a voice note', (tester) async {
    await pumpRecorder(tester);
    await tap(tester, 'Start recording');
    expect(find.text('Recording\u00A0· 0:00'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    expect(find.text('Recording\u00A0· 0:03'), findsOneWidget);

    await tap(tester, 'Stop recording');
    expect(recording!.seconds, 24);
    expect(find.text('Voice note for the client\u00A0· 0:24'), findsOneWidget);

    await tap(tester, 'Play');
    expect(voice.played.single, recording!.bytes);
    voice.end();
    await settle(tester);
    expect(find.byTooltip('Play'), findsOneWidget);

    await tapText(tester, 'Remove');
    expect(recording, isNull);
    expect(find.byTooltip('Start recording'), findsOneWidget);
  });

  testWidgets('no line begins with the dot before the length', (tester) async {
    recording = VoiceRecording(Uint8List(8), 24);
    await pumpRecorder(tester);
    addTearDown(tester.view.reset);
    for (var width = 260.0; width <= 420; width += 4) {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, 800);
      await tester.pump();
      final text = tester.renderObject<RenderParagraph>(
        find.descendant(
          of: find.textContaining('0:24'),
          matching: find.byType(RichText),
        ),
      );
      final dot = text.text.toPlainText().indexOf('·');
      final place = text
          .getBoxesForSelection(
            TextSelection(baseOffset: dot, extentOffset: dot + 1),
          )
          .single;
      expect(place.left, greaterThan(5), reason: '$width wide');
    }
  });

  testWidgets('stops by itself after a minute', (tester) async {
    await pumpRecorder(tester);
    await tap(tester, 'Start recording');
    await tester.pump(const Duration(seconds: 59));
    expect(recording, isNull);
    for (var i = 0; i < 3; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    expect(recording, isNotNull);
    expect(voice.calls, ['record', 'stop']);
  });

  testWidgets('says that the microphone is not allowed', (tester) async {
    voice.recordProblem = VoiceProblem.denied;
    await pumpRecorder(tester);
    await tap(tester, 'Start recording');
    expect(find.textContaining('may not use the microphone'), findsOneWidget);
    expect(find.byTooltip('Start recording'), findsOneWidget);
  });

  testWidgets('says when nothing was recorded', (tester) async {
    voice.recording = null;
    await pumpRecorder(tester);
    await tap(tester, 'Start recording');
    await tap(tester, 'Stop recording');
    expect(
      find.text('The phone could not record. Please try again.'),
      findsOneWidget,
    );
  });

  testWidgets('forgets a recording that is left', (tester) async {
    await pumpRecorder(tester);
    await tap(tester, 'Start recording');
    await tester.pumpWidget(const SizedBox());
    expect(voice.calls, ['record', 'discard']);
  });

  testWidgets('plays the voice note of a case and stops it', (tester) async {
    await pump(
      tester,
      const CaseVoiceNote(
        userId: 'c1',
        note: VoiceNote('l1/k1/a.m4a', 64),
        label: 'Voice note from your lawyer',
      ),
    );
    expect(
      find.text('Voice note from your lawyer\u00A0· 1:04'),
      findsOneWidget,
    );
    await tap(tester, 'Play');
    expect(notes.loaded, ['l1/k1/a.m4a']);
    expect(voice.played.single, [9]);
    await tap(tester, 'Stop');
    expect(voice.calls.last, 'stopPlaying');
    // It is not loaded twice.
    await tap(tester, 'Play');
    expect(notes.loaded, hasLength(1));
    voice.end();
    await settle(tester);
  });

  testWidgets('with large letters, what is at its end goes below the text', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pump(
      tester,
      const Padding(
        padding: EdgeInsets.symmetric(horizontal: 20),
        child: CaseVoiceNote(
          userId: 'c1',
          note: VoiceNote('l1/k1/a.m4a', 24),
          label: 'Voice note for the client',
          end: HaqChip('Shared'),
        ),
      ),
    );
    tester.view.physicalSize = const Size(320, 640);
    await tester.pump();
    final words = tester.getRect(
      find.text('Voice note for the client\u00A0· 0:24'),
    );
    final chip = tester.getRect(find.byType(HaqChip));
    expect(chip.top, greaterThanOrEqualTo(words.bottom));
    // All that the round button leaves.
    expect(words.width, greaterThan(200));
  });

  testWidgets('says when the sound cannot be loaded', (tester) async {
    notes.problem = VoiceNoteProblem.notDone;
    await pump(
      tester,
      const CaseVoiceNote(
        userId: 'c1',
        note: VoiceNote('l1/k1/a.m4a', 5),
        label: 'Voice note from your lawyer',
      ),
    );
    await tap(tester, 'Play');
    expect(find.textContaining('could not be played'), findsOneWidget);
    expect(find.byTooltip('Play'), findsOneWidget);
  });
}
