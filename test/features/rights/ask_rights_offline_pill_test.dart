import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/connectivity/connectivity_status.dart';
import 'package:haqsathi/features/rights/data/bundled_rights_content_repository.dart';
import 'package:haqsathi/features/rights/domain/rights_article.dart';
import 'package:haqsathi/features/rights/presentation/ask_rights_screen.dart';

import '../../support/feature_test_harness.dart';
import '../../support/profile_fakes.dart';

class _NoArticles implements RightsContentRepository {
  @override
  Future<List<RightsArticle>> articles() async => const [];
}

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

  testWidgets('Offline pill is hidden while the device is online', (
    tester,
  ) async {
    await start(tester, online: true);

    expect(find.text('Offline'), findsNothing);
    // The name of the app stands in the bar, as in the design.
    expect(find.text('HaqSathi', findRichText: true), findsOneWidget);
    expect(find.text('Ask Rights'), findsNothing);
  });

  testWidgets('Offline pill is shown when the device has no connection', (
    tester,
  ) async {
    await start(tester, online: false);

    expect(find.text('Offline'), findsOneWidget);
    expect(find.text('Ask Rights'), findsOneWidget);
  });

  testWidgets(
    'Offline pill is shown in Urdu when the device has no connection',
    (tester) async {
      await start(tester, online: false, locale: const Locale('ur'));

      expect(find.text('آف لائن'), findsOneWidget);
      expect(find.text('Offline'), findsNothing);
    },
  );
}
