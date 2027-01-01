import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/widgets/haq_parts.dart';
import 'package:haqsathi/core/text/bidi_isolate.dart';
import 'package:haqsathi/features/account/domain/account_status.dart';
import 'package:haqsathi/features/lawyer_profile/data/lawyer_work_repository.dart';
import 'package:haqsathi/features/lawyer_profile/data/supabase_lawyer_profile_repository.dart';
import 'package:haqsathi/features/lawyer_profile/domain/lawyer_profile.dart';
import 'package:haqsathi/features/lawyer_profile/presentation/lawyer_work_screen.dart';
import 'package:haqsathi/features/phone_sharing/data/supabase_phone_sharing_repository.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../support/fake_phone_sharing.dart';
import '../../support/feature_test_harness.dart';
import '../../support/profile_fakes.dart';
import '../../support/reading_order.dart';

class _Requests implements LawyerWorkRepository {
  _Requests(this.items);

  final List<LawyerWorkItem> items;
  Object? error;

  @override
  SupabaseClient get client => throw UnimplementedError('Not used in tests');

  @override
  Future<void> decide(String owner, String requestId, bool accept) async {}

  @override
  Future<List<LawyerWorkItem>> load(String owner, {required bool cases}) async {
    if (error case final failure?) throw failure;
    return items;
  }
}

/// A ready profile, so the Verified Advocate card is shown. Synthetic data.
/// A test can hold the load, as a slow network would, or make it fail.
class _Profile implements LawyerProfileRepository {
  Completer<void>? hold;
  Object? error;

  /// The practice areas this lawyer has chosen.
  List<int> chosen = const [];

  @override
  Future<LawyerProfile> load(String owner) async {
    await hold?.future;
    if (error case final failure?) throw failure;
    return _syntheticProfile(chosen);
  }

  @override
  Future<void> updateProfile(
    String owner, {
    required String? city,
    required String? bio,
    required String? officeAddress,
    required String? officeHours,
    required int experienceYears,
    required int consultationFeePaisa,
    required bool available,
    required bool acceptsProBono,
    required String? education,
    required String? caseHighlights,
  }) async {}

  @override
  Future<void> updateContacts(
    String owner, {
    required String? phone,
    required String? emergencyPhone,
  }) async {}

  @override
  Future<void> updateRelationships(
    String owner, {
    required LawyerProfile original,
    required List<String> languages,
    required List<String> courts,
    required List<int> practiceAreaIds,
  }) async {}

  @override
  Future<void> setOfficePin(
    String owner, {
    required bool share,
    double? latitude,
    double? longitude,
  }) async {}
}

LawyerProfile _syntheticProfile(List<int> chosen) => LawyerProfile(
  displayName: 'Synthetic Lawyer',
  verifiedLicense: 'TEST-1',
  barCouncil: 'Synthetic Council',
  available: true,
  acceptsProBono: false,
  experienceYears: 3,
  consultationFeePaisa: 10000,
  city: 'Synthetic City',
  bio: null,
  officeAddress: null,
  officeHours: null,
  phone: '12345',
  emergencyPhone: '67890',
  officePinSharedAt: null,
  languages: const ['en'],
  courts: const [],
  practiceAreaIds: chosen,
  // Every area there is, as the server gives them.
  practiceAreas: const [
    LawyerPracticeArea(3, 'Bail', 'ضمانت'),
    LawyerPracticeArea(1, 'Family', 'خاندانی'),
    LawyerPracticeArea(2, 'Tax', 'ٹیکس'),
  ],
  education: null,
  caseHighlights: null,
);

final _long = ('Synthetic situation. ' * 20).trim();

const _verifiedLawyer = AccountStatus(
  role: AccountRole.lawyer,
  isActive: true,
  lawyerStatus: LawyerApplicationStatus.verified,
  requiredConsentVersion: 'privacy-safety-v1',
  hasCurrentConsent: true,
);

void main() {
  late FakeCitizenSession auth;
  late _Profile profile;
  late _Requests work;
  late FakePhoneSharing sharing;

  setUp(() {
    auth = FakeCitizenSession()..status = _verifiedLawyer;
    profile = _Profile();
    sharing = FakePhoneSharing();
  });
  tearDown(() => auth.events.close());

  Future<void> start(
    WidgetTester tester, {
    required List<LawyerWorkItem> items,
    Object? error,
    Locale locale = const Locale('en'),
  }) {
    work = _Requests(items)..error = error;
    return pumpFeature(
      tester,
      screen: const LawyerWorkScreen(cases: false),
      locale: locale,
      overrides: [
        ...signedInOverrides(auth),
        lawyerWorkRepositoryProvider.overrideWithValue(work),
        lawyerProfileRepositoryProvider.overrideWithValue(profile),
        phoneSharingRepositoryProvider.overrideWithValue(sharing),
      ],
    );
  }

  Rect card(WidgetTester tester, String text) => tester.getRect(
    find.ancestor(of: find.text(text), matching: find.byType(HaqSection)),
  );

  const request = LawyerWorkItem(id: 'r1', title: 'emergency', status: 'sent');

  testWidgets('without a request the page helps to get one', (tester) async {
    await start(tester, items: const []);

    expect(find.text('0 New'), findsOneWidget);
    expect(find.text('Verified Advocate'), findsNothing);
    expectReadInOrder(tester, [
      'No requests yet',
      'Available for new requests',
      'Complete my profile',
      'Get more requests',
      'Add your office location and hours',
    ]);
    expect(find.text('Take free cases (pro bono)'), findsNothing);
  });

  testWidgets('a request tells who wrote, when and about what', (tester) async {
    final now = DateTime.now();
    await start(
      tester,
      items: [
        LawyerWorkItem(
          id: 'r1',
          title: 'emergency',
          status: 'sent',
          body: _long,
          citizenName: 'Synthetic Afridi',
          citizenCity: 'Peshawar',
          articles: const ['10', '14'],
          createdAt: DateTime(now.year, now.month, now.day, 10, 15),
        ),
      ],
    );
    final card = find.ancestor(
      of: find.text(isolated('Synthetic Afridi')),
      matching: find.byType(HaqSection),
    );
    for (final words in const [
      'Today\u00A0· 10:15\u00A0AM',
      'Emergency',
      'Art. 10',
      'Art. 14',
      'Accept',
      'Decline',
    ]) {
      expect(
        find.descendant(of: card, matching: find.text(words)),
        findsOneWidget,
        reason: words,
      );
    }

    // Opening it shows all of the situation.
    await tapText(tester, isolated(_long));
    await waitForMotion(tester);
    final sheet = find.byType(BottomSheet);
    expect(sheet, findsOneWidget);
    expect(
      find.descendant(of: sheet, matching: find.textContaining('Peshawar')),
      findsOneWidget,
    );
  });

  testWidgets('what the design does not show is behind the three dots', (
    tester,
  ) async {
    await start(tester, items: const [request]);
    expect(find.text('Report this person'), findsNothing);
    await openMenu(tester);
    expect(find.text('Report this person'), findsOneWidget);
    expect(find.text('Block'), findsOneWidget);
  });

  for (final (locale, areas) in const [
    ('en', 'Bail\u00A0· Tax'),
    ('ur', 'ضمانت\u00A0· ٹیکس'),
  ]) {
    testWidgets('the card lists only the chosen practice areas ($locale)', (
      tester,
    ) async {
      profile.chosen = const [2, 3];
      await start(tester, items: const [request], locale: Locale(locale));

      expect(find.text('$areas\u00A0· Synthetic City'), findsOneWidget);
    });

    testWidgets('the card lists no practice area if none is chosen ($locale)', (
      tester,
    ) async {
      await start(tester, items: const [request], locale: Locale(locale));

      expect(find.text('Synthetic City'), findsOneWidget);
    });
  }

  testWidgets('a thin line stands between two requests', (tester) async {
    await start(
      tester,
      items: const [
        LawyerWorkItem(
          id: 'r1',
          title: 'emergency',
          status: 'sent',
          body: 'Synthetic situation one',
        ),
        LawyerWorkItem(
          id: 'r2',
          title: 'legal_issue',
          status: 'sent',
          body: 'Synthetic situation two',
        ),
      ],
    );

    final identity = card(tester, 'Synthetic Lawyer');
    final first = card(tester, isolated('Synthetic situation one'));
    final second = card(tester, isolated('Synthetic situation two'));

    // 22 dp above and below it.
    expect(second.top - first.bottom, moreOrLessEquals(45, epsilon: 0.01));
    expect(first.top, greaterThan(identity.bottom));
  });

  testWidgets('a list that cannot load offers Try again, which loads it', (
    tester,
  ) async {
    await start(tester, items: const [], error: StateError('network'));

    expect(find.text('Unable to load. Please try again.'), findsOneWidget);
    expect(find.text('Retry'), findsNothing);

    work.error = null;
    await tapText(tester, 'Try again');

    expect(find.text('Unable to load. Please try again.'), findsNothing);
    expect(find.text('No requests yet'), findsOneWidget);
  });

  testWidgets('an accepted request is read in the order of the screen', (
    tester,
  ) async {
    sharing.otherPhone = '+000000323';
    await start(
      tester,
      items: const [
        LawyerWorkItem(
          id: 'r2',
          title: 'emergency',
          status: 'accepted',
          body: 'Synthetic situation',
        ),
      ],
    );
    await tapText(tester, 'Accepted (1)');

    expectReadInOrder(tester, [
      'Synthetic situation',
      'Call',
      'Share my phone number with this citizen',
    ]);
  });

  testWidgets('an accepted request offers phone sharing, a new one does not', (
    tester,
  ) async {
    await start(
      tester,
      items: const [
        LawyerWorkItem(id: 'r1', title: 'emergency', status: 'sent'),
        LawyerWorkItem(id: 'r2', title: 'emergency', status: 'accepted'),
      ],
    );
    expect(sharing.asked, isEmpty);

    await tapText(tester, 'Accepted (1)');
    expect(sharing.asked, ['first/r2']);
    await tapText(tester, 'Share my phone number with this citizen');
    expect(find.textContaining('Only this citizen can see it'), findsOneWidget);
    expect(sharing.sent, isEmpty);
    await tapText(tester, 'Share');
    expect(sharing.sent, [true]);
  });

  for (final (locale, list, declined, cancelled, labels) in const [
    (
      'en',
      'Declined (2)',
      'Declined',
      'Cancelled',
      ['New', 'Accepted', 'Declined'],
    ),
    ('ur', 'مسترد (2)', 'مسترد', 'منسوخ', ['نئی', 'قبول', 'مسترد']),
  ]) {
    testWidgets('Declined holds the cancelled requests too ($locale)', (
      tester,
    ) async {
      await start(
        tester,
        locale: Locale(locale),
        items: const [
          LawyerWorkItem(id: 'r1', title: 'emergency', status: 'sent'),
          LawyerWorkItem(id: 'r2', title: 'emergency', status: 'declined'),
          LawyerWorkItem(id: 'r3', title: 'emergency', status: 'cancelled'),
        ],
      );
      expect(
        [
          for (final tile in tester.widgetList<HaqMetric>(
            find.byType(HaqMetric),
          ))
            (tile.label, tile.value),
        ],
        [(labels[0], '1'), (labels[1], '0'), (labels[2], '2')],
      );
      expect(find.text(cancelled), findsNothing);

      await tapText(tester, list);

      expect(find.widgetWithText(HaqChip, declined), findsOneWidget);
      expect(find.widgetWithText(HaqChip, cancelled), findsOneWidget);
      expect(find.byType(HaqSection), findsNWidgets(3));
    });
  }

  testWidgets('the list waits for the Verified Advocate card, so the card '
      'never pushes it down', (tester) async {
    // The list is loaded; the profile behind the card is still on its way.
    profile.hold = Completer<void>();
    await start(tester, items: const [request]);

    expect(find.text('New (1)'), findsNothing);
    expect(find.text('Synthetic Lawyer'), findsNothing);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);

    profile.hold!.complete();
    await settle(tester);

    // Both arrive together, the card above the list.
    final identity = card(tester, 'Synthetic Lawyer');
    expect(
      tester.getRect(find.text('New (1)')).top,
      greaterThan(identity.bottom),
    );
    expect(find.byType(LinearProgressIndicator), findsNothing);
  });

  testWidgets('when the profile cannot load, the list shows without the card', (
    tester,
  ) async {
    profile.error = StateError('network');
    await start(tester, items: const []);

    expect(find.text('Available for new requests'), findsNothing);
    expect(find.text('No requests yet'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNothing);
  });

  testWidgets('a profile source that fails at once does not hold the list', (
    tester,
  ) async {
    // The failure comes while the profile state is first built, before any
    // request; it must still end the wait.
    await pumpFeature(
      tester,
      screen: const LawyerWorkScreen(cases: false),
      overrides: [
        ...signedInOverrides(auth),
        lawyerWorkRepositoryProvider.overrideWithValue(_Requests(const [])),
        lawyerProfileRepositoryProvider.overrideWith(
          (ref) => throw StateError('no client'),
        ),
      ],
    );

    expect(find.text('Available for new requests'), findsNothing);
    expect(find.text('No requests yet'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNothing);
  });
}
