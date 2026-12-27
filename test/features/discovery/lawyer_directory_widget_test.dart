import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/haqsathi_app.dart';
import 'package:haqsathi/app/router/app_router.dart';
import 'package:haqsathi/app/router/route_access.dart';
import 'package:haqsathi/core/platform/external_app.dart';
import 'package:haqsathi/features/account/data/supabase_account_status_repository.dart';
import 'package:haqsathi/features/account/domain/account_status.dart';
import 'package:haqsathi/features/auth/data/oauth_attempt_store.dart';
import 'package:haqsathi/features/auth/data/supabase_authentication_repository.dart';
import 'package:haqsathi/features/discovery/data/supabase_lawyer_directory_repository.dart';
import 'package:haqsathi/features/discovery/domain/lawyer_directory.dart';
import 'package:haqsathi/features/profile/data/supabase_citizen_profile_repository.dart';
import 'package:haqsathi/features/profile/domain/citizen_profile.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/choose_city.dart';
import '../../support/account_home.dart';
import '../../support/fake_oauth_attempt_store.dart';
import '../../support/profile_fakes.dart';

const category = PracticeCategory(id: 1, nameEn: 'Family', nameUr: 'خاندانی');
const lawyer = DirectoryLawyer(
  id: 'other',
  name: 'Synthetic Lawyer',
  city: 'Test City',
  experienceYears: 5,
  feePaisa: 125050,
  proBono: true,
  categories: [category],
  languages: ['ur'],
);

class FakeDirectory
    implements LawyerDirectoryRepository, LawyerPortfolioRepository {
  bool fail = false;
  bool empty = false;
  List<DirectoryLawyer> results = [lawyer];
  List<PracticeCategory> categories = const [category];
  DirectoryLawyer portfolioLawyer = lawyer;
  Completer<DirectoryPage>? delayed;
  bool portfolioMissing = false;
  bool portfolioError = false;
  Completer<LawyerPortfolio?>? portfolioDelayed;
  final portfolioCalls = <String>[];
  @override
  Future<LawyerPortfolio?> loadPortfolio(String userId, String lawyerId) async {
    portfolioCalls.add(lawyerId);
    if (portfolioError) throw StateError('private');
    if (portfolioDelayed != null) return portfolioDelayed!.future;
    if (portfolioMissing) return null;
    return LawyerPortfolio(
      summary: portfolioLawyer,
      courts: const ['Synthetic court'],
      bio: 'Synthetic biography',
      education: 'Synthetic education',
      officeAddress: 'Synthetic office',
      officeHours: '10-5',
      officePin: (latitude: 1, longitude: 2),
    );
  }

  final calls = <({String owner, DirectoryQuery query})>[];
  @override
  Future<DirectoryPage> search(
    String userId,
    DirectoryQuery query, {
    String? homeCity,
  }) async {
    calls.add((owner: userId, query: query));
    if (fail) throw StateError('private');
    if (delayed != null) return delayed!.future;
    return DirectoryPage(
      lawyers: empty || userId == 'second' ? [] : results,
      categories: categories,
      hasMore: !empty && query.offset == 0,
    );
  }
}

void main() {
  late FakeCitizenSession auth;
  late FakeDirectory repo;
  late List<Uri> directions;
  setUp(() {
    auth = FakeCitizenSession();
    repo = FakeDirectory();
    directions = [];
  });
  tearDown(() => auth.events.close());
  Future<void> start(
    WidgetTester tester, {
    CitizenProfileRepository? profiles,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authenticationRepositoryProvider.overrideWithValue(auth),
          accountStatusRepositoryProvider.overrideWithValue(auth),
          oauthAttemptStoreProvider.overrideWithValue(FakeOAuthAttemptStore()),
          lawyerDirectoryRepositoryProvider.overrideWithValue(repo),
          lawyerPortfolioRepositoryProvider.overrideWithValue(repo),
          citizenProfileRepositoryProvider.overrideWithValue(
            profiles ?? FakeProfiles(),
          ),
          externalAppProvider.overrideWithValue((uri) async {
            directions.add(uri);
            return false;
          }),
        ],
        child: const HaqSathiApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> open(WidgetTester tester) async {
    await tester.ensureVisible(find.text('Find a lawyer'));
    await tester.tap(find.text('Find a lawyer'));
    await tester.pumpAndSettle();
  }

  Future<void> reveal(WidgetTester tester, Finder target) async {
    final scrollable = find
        .descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        )
        .first;
    if (target.evaluate().isEmpty) {
      // Lazy lists do not build items above the viewport, and
      // scrollUntilVisible only drags up. Return to the top first.
      await tester.drag(scrollable, const Offset(0, 4000));
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 20));
      }
    }
    await tester.scrollUntilVisible(target, 150, scrollable: scrollable);
    await tester.ensureVisible(target);
    await tester.pump();
  }

  testWidgets('practice areas keep one order in English and in Urdu', (
    tester,
  ) async {
    // By their Urdu names they would run the other way.
    repo.categories = const [
      PracticeCategory(id: 3, nameEn: 'Bail', nameUr: 'ضمانت'),
      PracticeCategory(id: 1, nameEn: 'Family', nameUr: 'خاندانی'),
      PracticeCategory(id: 2, nameEn: 'Tax', nameUr: 'ٹیکس'),
    ];
    List<String?> chips() => [
      for (final chip in tester.widgetList<ChoiceChip>(find.byType(ChoiceChip)))
        (chip.label as Text).data,
    ];

    await start(tester);
    await open(tester);
    await reveal(tester, find.text('Bail'));
    expect(chips(), ['All categories', 'Bail', 'Family', 'Tax']);

    await tester.tap(find.text('اردو').first);
    await tester.pumpAndSettle();
    await reveal(tester, find.text('ضمانت'));
    expect(chips(), ['تمام شعبے', 'ضمانت', 'خاندانی', 'ٹیکس']);
  });

  testWidgets('directory cards use singular and plural experience wording', (
    tester,
  ) async {
    repo.results = [
      for (final years in [0, 1, 2])
        DirectoryLawyer(
          id: 'lawyer-$years',
          name: 'Synthetic $years',
          city: null,
          experienceYears: years,
          feePaisa: 0,
          proBono: false,
          categories: const [],
          languages: const [],
        ),
    ];
    await start(tester);
    await open(tester);
    for (final label in [
      'Experience: 0 years',
      'Experience: 1 year',
      'Experience: 2 years',
    ]) {
      await reveal(tester, find.text(label));
      expect(find.text(label), findsOneWidget);
    }
    expect(find.text('Experience: 1 years'), findsNothing);
  });

  testWidgets('directory cards localize Pashto in English and Urdu', (
    tester,
  ) async {
    repo.results = [
      const DirectoryLawyer(
        id: 'pashto-speaker',
        name: 'Synthetic Lawyer',
        city: null,
        experienceYears: 1,
        feePaisa: 0,
        proBono: false,
        categories: [],
        languages: ['ps', 'xx'],
      ),
    ];
    await start(tester);
    await open(tester);
    await reveal(tester, find.text('Languages: Pashto, xx'));
    expect(find.text('Languages: Pashto, xx'), findsOneWidget);
    await tester.tap(find.text('اردو').first);
    await tester.pumpAndSettle();
    await reveal(tester, find.text('زبانیں: پشتو, xx'));
    expect(find.text('زبانیں: پشتو, xx'), findsOneWidget);
    expect(find.textContaining('زبانیں: ps'), findsNothing);
  });

  testWidgets('portfolio localizes Pashto and retains unknown codes', (
    tester,
  ) async {
    repo.portfolioLawyer = const DirectoryLawyer(
      id: 'other',
      name: 'Synthetic Lawyer',
      city: null,
      experienceYears: 1,
      feePaisa: 0,
      proBono: false,
      categories: [],
      languages: ['ps', 'xx'],
    );
    await start(tester);
    await open(tester);
    await reveal(tester, find.widgetWithText(OutlinedButton, 'Profile'));
    await tester.tap(find.widgetWithText(OutlinedButton, 'Profile'));
    await tester.pumpAndSettle();
    await reveal(tester, find.text('Pashto · xx'));
    expect(find.text('Pashto · xx'), findsOneWidget);
    await tester.tap(find.text('اردو').first);
    await tester.pumpAndSettle();
    await reveal(tester, find.text('پشتو · xx'));
    expect(find.text('پشتو · xx'), findsOneWidget);
    expect(find.text('ps · xx'), findsNothing);
  });

  testWidgets('search, category and paging use explicit filters', (
    tester,
  ) async {
    await start(tester);
    await open(tester);
    await tester.enterText(find.byType(TextFormField).at(0), 'Syn');
    await tester.tap(find.byTooltip('Filter by'));
    await tester.pumpAndSettle();
    await typeCity(tester, 'Test City');
    await tester.enterText(find.byType(TextFormField).at(2), '1500');
    await tester.ensureVisible(find.widgetWithText(ChoiceChip, 'Family').last);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Family').last);
    await tester.ensureVisible(find.text('Apply filters'));
    await tester.tap(find.text('Apply filters'));
    await tester.pumpAndSettle();
    expect(repo.calls.last.query.city, 'Test City');
    expect(repo.calls.last.query.maximumFeePaisa, 150000);
    expect(repo.calls.last.query.categoryId, 1);
    await reveal(tester, find.text('Next page'));
    await tester.tap(find.text('Next page'));
    await tester.pumpAndSettle();
    expect(repo.calls.last.query.offset, 20);
    expect(repo.calls.last.query.name, 'Syn');
  });
  testWidgets('filter sheet validates and discards cancelled edits', (
    tester,
  ) async {
    await start(tester);
    await open(tester);
    await tester.tap(find.byTooltip('Filter by'));
    await tester.pumpAndSettle();
    await typeCity(tester, 'Discarded City');
    await tester.enterText(find.byType(TextFormField).at(2), 'invalid');
    await tester.ensureVisible(find.text('Apply filters'));
    await tester.tap(find.text('Apply filters'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.text('Enter a non-negative whole amount in PKR.'),
    );
    expect(
      find.text('Enter a non-negative whole amount in PKR.'),
      findsOneWidget,
    );
    await tester.ensureVisible(find.byTooltip('Close'));
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(repo.calls.last.query.city, isEmpty);
    await tester.tap(find.byTooltip('Filter by'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<TextFormField>(find.byType(TextFormField).at(1))
          .controller!
          .text,
      isEmpty,
    );
  });
  testWidgets('filters survive paging and reset clears all selections', (
    tester,
  ) async {
    await start(tester);
    await open(tester);
    await tester.tap(find.byTooltip('Filter by'));
    await tester.pumpAndSettle();
    for (final label in ['Under 1 year', '5–9 years']) {
      final option = find.widgetWithText(CheckboxListTile, label);
      await tester.ensureVisible(option);
      await tester.tap(option);
      await tester.pump();
    }
    for (final label in ['Urdu', 'Pashto']) {
      final option = find.widgetWithText(FilterChip, label);
      await tester.ensureVisible(option);
      await tester.tap(option);
      await tester.pump();
    }
    final free = find.widgetWithText(SwitchListTile, 'Free cases only');
    await tester.ensureVisible(free);
    await tester.tap(free);
    await tester.pump();
    await tester.ensureVisible(find.text('Apply filters'));
    await tester.tap(find.text('Apply filters'));
    await tester.pumpAndSettle();
    expect(
      repo.calls.last.query.experienceMask,
      ExperienceRange.underOne.bit | ExperienceRange.fiveToNine.bit,
    );
    expect(
      repo.calls.last.query.languageMask,
      DirectoryLanguage.urdu.bit | DirectoryLanguage.pashto.bit,
    );
    expect(repo.calls.last.query.freeOnly, isTrue);
    await reveal(tester, find.text('Next page'));
    await tester.tap(find.text('Next page'));
    await tester.pumpAndSettle();
    expect(repo.calls.last.query.offset, 20);
    expect(
      repo.calls.last.query.experienceMask,
      ExperienceRange.underOne.bit | ExperienceRange.fiveToNine.bit,
    );
    expect(
      repo.calls.last.query.languageMask,
      DirectoryLanguage.urdu.bit | DirectoryLanguage.pashto.bit,
    );
    expect(repo.calls.last.query.freeOnly, isTrue);
    await reveal(tester, find.byTooltip('Filter by'));
    await tester.tap(find.byTooltip('Filter by'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Reset filters'));
    await tester.tap(find.text('Reset filters'));
    await tester.pump();
    await tester.tap(find.text('Apply filters'));
    await tester.pumpAndSettle();
    expect(repo.calls.last.query.experienceMask, 0);
    expect(repo.calls.last.query.languageMask, 0);
    expect(repo.calls.last.query.freeOnly, isFalse);
    expect(repo.calls.last.query.offset, 0);
  });
  testWidgets(
    'portfolio opens by ID, renders public data and handles external map failure',
    (tester) async {
      await start(tester);
      await open(tester);
      await reveal(tester, find.widgetWithText(OutlinedButton, 'Profile'));
      await tester.tap(find.widgetWithText(OutlinedButton, 'Profile'));
      await tester.pumpAndSettle();
      expect(repo.portfolioCalls, ['other']);
      expect(find.text('Synthetic Lawyer'), findsOneWidget);
      expect(find.text('Verified'), findsOneWidget);
      await reveal(tester, find.text('Get directions'));
      await tester.tap(find.text('Get directions'));
      await tester.pumpAndSettle();
      expect(directions.single.toString(), 'geo:1.0,2.0?q=1.0,2.0');
      expect(
        find.text('No map app could open this office pin.'),
        findsOneWidget,
      );
    },
  );
  testWidgets('missing portfolio and retry are explicit after an RPC failure', (
    tester,
  ) async {
    await start(tester);
    await open(tester);
    repo.portfolioError = true;
    await reveal(tester, find.widgetWithText(OutlinedButton, 'Profile'));
    await tester.tap(find.widgetWithText(OutlinedButton, 'Profile'));
    await tester.pumpAndSettle();
    expect(find.textContaining('could not be loaded'), findsOneWidget);
    repo.portfolioError = false;
    repo.portfolioMissing = true;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.textContaining('no longer available'), findsOneWidget);
    expect(find.text('Verified'), findsNothing);
  });
  testWidgets(
    'failure and retry show an empty state without private error details',
    (tester) async {
      repo.fail = true;
      await start(tester);
      await open(tester);
      await reveal(tester, find.textContaining('could not be loaded'));
      expect(find.textContaining('could not be loaded'), findsOneWidget);
      expect(find.text('private'), findsNothing);
      repo.fail = false;
      repo.empty = true;
      await reveal(tester, find.text('Try again'));
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      await reveal(tester, find.textContaining('No available lawyers'));
      expect(find.textContaining('No available lawyers'), findsOneWidget);
    },
  );
  testWidgets('citizen session change discards a delayed directory result', (
    tester,
  ) async {
    await start(tester);
    await openAccountHome(tester);
    repo.delayed = Completer<DirectoryPage>();
    await tester.tap(find.text('Find a lawyer'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    // Design frame S23: placeholder cards and a note while loading.
    await reveal(tester, find.text('Looking for lawyers…'));
    expect(find.text('Looking for lawyers…'), findsOneWidget);
    final note = find.textContaining(
      'You can still read your rights while you wait',
    );
    await reveal(tester, note);
    expect(note, findsOneWidget);
    final old = repo.delayed!;
    repo.delayed = null;
    auth.switchTo('second');
    await tester.pumpAndSettle();
    old.complete(
      const DirectoryPage(
        lawyers: [lawyer],
        categories: [category],
        hasMore: false,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Synthetic Lawyer'), findsNothing);
  });
  testWidgets('loading placeholders hold still when motion is reduced', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await start(tester);
    await openAccountHome(tester);
    repo.delayed = Completer<DirectoryPage>();
    await tester.tap(find.text('Find a lawyer'));
    // Nothing animates while loading, so the frames settle.
    await tester.pumpAndSettle();
    await reveal(tester, find.text('Looking for lawyers…'));
    expect(find.text('Looking for lawyers…'), findsOneWidget);
    final pending = repo.delayed!;
    repo.delayed = null;
    pending.complete(
      const DirectoryPage(lawyers: [lawyer], categories: [], hasMore: false),
    );
    await tester.pumpAndSettle();
    await reveal(tester, find.text('Synthetic Lawyer'));
    expect(find.text('Looking for lawyers…'), findsNothing);
  });
  testWidgets('admin cannot open citizen directory directly', (tester) async {
    auth.status = const AccountStatus(
      role: AccountRole.admin,
      isActive: true,
      lawyerStatus: null,
      requiredConsentVersion: 'privacy-safety-v1',
      hasCurrentConsent: true,
    );
    await start(tester);
    final scope = ProviderScope.containerOf(
      tester.element(find.byType(HaqSathiApp)),
    );
    scope.read(appRouterProvider).go(lawyerDirectoryPath);
    await tester.pumpAndSettle();
    expect(repo.calls, isEmpty);
    // The admin is sent to their own home screen instead.
    expect(
      scope
          .read(appRouterProvider)
          .routerDelegate
          .currentConfiguration
          .uri
          .path,
      adminOverviewPath,
    );
  });
  testWidgets('Urdu dark directory scrolls on a narrow large-text screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.localesTestValue = const [Locale('ur')];
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    tester.platformDispatcher.textScaleFactorTestValue = 1.4;
    addTearDown(() {
      tester.view.reset();
      tester.platformDispatcher.clearLocalesTestValue();
      tester.platformDispatcher.clearPlatformBrightnessTestValue();
      tester.platformDispatcher.clearTextScaleFactorTestValue();
    });
    await start(tester);
    await reveal(tester, find.text('وکیل تلاش کریں'));
    await tester.tap(find.text('وکیل تلاش کریں'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('فلٹر کریں'), findsOneWidget);
    await tester.tap(find.byTooltip('فلٹر کریں'));
    await tester.pumpAndSettle();
    expect(find.text('کام کا تجربہ'), findsOneWidget);
    final pashto = find.widgetWithText(FilterChip, 'پشتو');
    await tester.ensureVisible(pashto);
    await tester.tap(pashto);
    await tester.pump();
    expect(tester.widget<FilterChip>(pashto).selected, isTrue);
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.byIcon(Icons.close));
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    await reveal(tester, find.text('Synthetic Lawyer'));
    final target = tester.element(find.text('Synthetic Lawyer'));
    expect(Directionality.of(target), TextDirection.rtl);
    expect(Theme.of(target).brightness, Brightness.dark);
    expect(find.text('وکلاء'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('directory search runs as you type and on the search key', (
    tester,
  ) async {
    await start(tester);
    await open(tester);
    await tester.enterText(find.byType(TextFormField).at(0), 'Lawy');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(repo.calls.last.query.name, 'Lawy');
    await tester.enterText(find.byType(TextFormField).at(0), 'Syn');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(repo.calls.last.query.name, 'Syn');
  });
  testWidgets('a fee of 0 reads "Free consultation"', (tester) async {
    repo.results = const [
      DirectoryLawyer(
        id: 'other',
        name: 'Synthetic Lawyer',
        city: 'Test City',
        experienceYears: 5,
        feePaisa: 0,
        proBono: false,
        categories: [category],
        languages: ['ur'],
      ),
    ];
    await start(tester);
    await open(tester);
    await reveal(tester, find.text('Synthetic Lawyer'));

    expect(find.text('Free consultation'), findsOneWidget);
  });

  testWidgets('directory has no Search, Back or Sign out controls', (
    tester,
  ) async {
    await start(tester);
    await open(tester);
    expect(find.text('Search'), findsNothing);
    expect(find.byType(BackButton), findsNothing);
    expect(find.text('Sign out'), findsNothing);
    expect(
      find.text(
        'No emergency? You can still talk to a lawyer about any legal question.',
      ),
      findsOneWidget,
    );
  });
  testWidgets('city pill shows the profile city', (tester) async {
    await start(tester);
    await open(tester);
    expect(find.text('City One'), findsOneWidget);
  });
  testWidgets('city pill is hidden when the profile has no city', (
    tester,
  ) async {
    await start(
      tester,
      profiles: FakeProfiles()
        ..first = const CitizenProfile(displayName: 'Test Citizen'),
    );
    await open(tester);
    expect(find.text('City One'), findsNothing);
  });
  testWidgets('English portfolio biography keeps its direction in Urdu', (
    tester,
  ) async {
    tester.platformDispatcher.localesTestValue = const [Locale('ur')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    await start(tester);
    await reveal(tester, find.text('وکیل تلاش کریں'));
    await tester.tap(find.text('وکیل تلاش کریں'));
    await tester.pumpAndSettle();
    await reveal(tester, find.text('پروفائل'));
    await tester.tap(find.text('پروفائل'));
    await tester.pumpAndSettle();
    await reveal(tester, find.text('Synthetic biography'));
    expect(
      tester.widget<Text>(find.text('Synthetic biography')).textDirection,
      TextDirection.ltr,
    );
  });
}
