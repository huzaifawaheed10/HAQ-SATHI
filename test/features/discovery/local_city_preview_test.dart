import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/discovery/presentation/local_city_preview.dart';
import 'package:haqsathi/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<void> start(
    WidgetTester tester,
    Future<LocalCityResult?> Function(String) lookup, {
    Locale? locale,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [localCityPreviewProvider.overrideWithValue(lookup)],
        child: MaterialApp(
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(
            body: SingleChildScrollView(child: LocalCityPreview()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'ambiguous provisional city requires explicit selection, distance stays unavailable',
    (tester) async {
      await start(
        tester,
        (name) async => name == 'Lahore'
            ? (id: 1172451, en: 'Lahore', ur: 'لاہور', ambiguous: true)
            : null,
      );
      await tester.enterText(find.byType(TextField), 'Lahore');
      await tester.tap(find.text('Check city locally'));
      await tester.pumpAndSettle();
      expect(find.textContaining('more than one place'), findsOneWidget);
      expect(find.textContaining('Provisional city selected'), findsNothing);
      await tester.tap(find.widgetWithText(OutlinedButton, 'Lahore'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Provisional city selected'), findsOneWidget);
      expect(find.textContaining('Distance is unavailable'), findsWidgets);
    },
  );

  testWidgets('unknown and failed lookups remain unavailable', (tester) async {
    await start(tester, (name) async {
      if (name == 'failure') throw StateError('private');
      return null;
    });
    for (final input in ['unknown', 'failure']) {
      await tester.enterText(find.byType(TextField), input);
      await tester.tap(find.text('Check city locally'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          input == 'failure'
              ? 'The local city reference could not be opened. Try again; distance remains unavailable.'
              : 'No provisional city match is available. Distance remains unavailable.',
        ),
        findsOneWidget,
      );
      expect(find.text('private'), findsNothing);
    }
  });

  testWidgets('editing discards stale results', (tester) async {
    final pending = Completer<LocalCityResult?>();
    await start(tester, (_) => pending.future);
    await tester.enterText(find.byType(TextField), 'Lahore');
    await tester.tap(find.text('Check city locally'));
    await tester.pump();
    await tester.enterText(find.byType(TextField), 'unknown');
    pending.complete((id: 1172451, en: 'Lahore', ur: 'لاہور', ambiguous: true));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(OutlinedButton, 'Lahore'), findsNothing);
    expect(find.textContaining('Provisional city selected'), findsNothing);
  });

  testWidgets('Urdu preview keeps RTL and requires an explicit city choice', (
    tester,
  ) async {
    await start(
      tester,
      (name) async => name == 'لاہور'
          ? (id: 1172451, en: 'Lahore', ur: 'لاہور', ambiguous: true)
          : null,
      locale: const Locale('ur'),
    );
    await tester.enterText(find.byType(TextField), 'لاہور');
    await tester.tap(find.text('شہر مقامی طور پر دیکھیں'));
    await tester.pumpAndSettle();
    final choice = find.widgetWithText(OutlinedButton, 'لاہور');
    expect(choice, findsOneWidget);
    expect(Directionality.of(tester.element(choice)), TextDirection.rtl);
    await tester.tap(choice);
    await tester.pumpAndSettle();
    expect(
      find.text('پیش نظارے کے لیے عارضی شہر منتخب ہے۔ فاصلہ دستیاب نہیں۔'),
      findsOneWidget,
    );
  });
}
