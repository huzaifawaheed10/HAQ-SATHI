import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/connectivity/connectivity_status.dart';
import 'package:haqsathi/app/router/route_access.dart';
import 'package:haqsathi/features/rights/data/bundled_rights_content_repository.dart';
import 'package:haqsathi/features/rights/domain/rights_article.dart';
import 'package:haqsathi/features/rights/presentation/ask_rights_screen.dart';

import '../../support/content_files.dart';
import '../../support/feature_test_harness.dart';
import '../../support/profile_fakes.dart';

class _NoArticles implements RightsContentRepository {
  @override
  Future<List<RightsArticle>> articles() async => const [];
}

const _offlineBanner = 'You are offline. Lawyer search needs internet.';
const _rowsOffline = 'Rights and the bundled Emergency steps work offline.';
const _rowsContact = 'The saved emergency contact needs a connection.';

void main() {
  late FakeCitizenSession auth;

  setUp(() => auth = FakeCitizenSession());
  tearDown(() => auth.events.close());

  Future<void> start(
    WidgetTester tester, {
    required bool online,
    Locale locale = const Locale('en'),
  }) => pumpFeature(
    tester,
    screen: const AskRightsScreen(),
    locale: locale,
    overrides: [
      ...signedInOverrides(auth),
      rightsContentRepositoryProvider.overrideWithValue(_NoArticles()),
      onlineStatusProvider.overrideWith((ref) => Stream.value(online)),
    ],
  );

  testWidgets('offline shows the banner and rows, and hides Find a lawyer', (
    tester,
  ) async {
    await start(tester, online: false);

    expect(find.text(_offlineBanner), findsOneWidget);
    expect(find.text(_rowsOffline), findsOneWidget);
    expect(find.text(_rowsContact), findsOneWidget);
    expect(find.text('Find a lawyer'), findsNothing);
  });

  testWidgets('online hides the banner and rows, and shows Find a lawyer', (
    tester,
  ) async {
    await start(tester, online: true);

    expect(find.text(_offlineBanner), findsNothing);
    expect(find.text(_rowsOffline), findsNothing);
    expect(find.text('Find a lawyer'), findsOneWidget);
  });

  testWidgets('Find a lawyer opens the lawyer directory', (tester) async {
    await start(tester, online: true);

    await tapText(tester, 'Find a lawyer');
    await settle(tester);

    expect(find.text('STUB $lawyerDirectoryPath'), findsOneWidget);
  });

  testWidgets('offline, the bundled articles load and search works', (
    tester,
  ) async {
    // The app's own repository, reading the draft file as a debug build has it.
    await pumpFeature(
      tester,
      screen: const AskRightsScreen(),
      overrides: [
        ...signedInOverrides(auth),
        onlineStatusProvider.overrideWith((ref) => Stream.value(false)),
        rightsContentRepositoryProvider.overrideWithValue(
          BundledRightsContentRepository(bundle: ContentFiles()),
        ),
      ],
    );

    expect(find.text(_offlineBanner), findsOneWidget);
    expect(find.text('Security of person'), findsOneWidget);
    expect(find.text('Safeguards on arrest and detention'), findsOneWidget);

    await tester.enterText(find.byType(EditableText), 'magistrate');
    await settle(tester);

    expect(find.text('Safeguards on arrest and detention'), findsOneWidget);
    expect(find.text('Security of person'), findsNothing);
  });

  testWidgets('offline copy is shown in Urdu', (tester) async {
    await start(tester, online: false, locale: const Locale('ur'));

    expect(
      find.text('آپ آف لائن ہیں۔ وکیل تلاش کرنے کے لیے انٹرنیٹ چاہیے۔'),
      findsOneWidget,
    );
    expect(
      find.text('حقوق اور بنڈل شدہ ایمرجنسی اقدامات آف لائن کام کرتے ہیں۔'),
      findsOneWidget,
    );
    expect(find.text('وکیل تلاش کریں'), findsNothing);
  });
}
