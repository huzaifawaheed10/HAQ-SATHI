import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/widgets/entry_page.dart';
import 'package:haqsathi/app/widgets/feedback_states.dart';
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
    find.ancestor(of: find.text(text), matching: find.byType(EntryCard)),
  );

  testWidgets(
    'the Verified Advocate card and No requests yet are 12 px apart',
    (tester) async {
      await start(tester, items: const []);

      final identity = card(tester, 'Verified Advocate');
      final empty = tester.getRect(find.byType(HaqEmptyState));

      expect(empty.top - identity.bottom, moreOrLessEquals(12, epsilon: 0.01));
    },
  );

  for (final (locale, areas) in const [
    ('en', 'Bail · Tax'),
    ('ur', 'ضمانت · ٹیکس'),
  ]) {
    testWidgets('the card lists only the chosen practice areas ($locale)', (
      tester,
    ) async {
      profile.chosen = const [2, 3];
      await start(tester, items: const [], locale: Locale(locale));

      expect(find.text('$areas · Synthetic City'), findsOneWidget);
    });

    testWidgets('the card lists no practice area if none is chosen ($locale)', (
      tester,
    ) async {
      await start(tester, items: const [], locale: Locale(locale));

      expect(find.text('Synthetic City'), findsOneWidget);
    });
  }

  testWidgets('request cards are 12 px apart', (tester) async {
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

    final identity = card(tester, 'Verified Advocate');
    final filter = tester.getRect(
      find.byWidgetPredicate((widget) => widget is SegmentedButton),
    );
    final first = card(tester, isolated('Synthetic situation one'));
    final second = card(tester, isolated('Synthetic situation two'));

    expect(second.top - first.bottom, moreOrLessEquals(12, epsilon: 0.01));
    // The Verified Advocate card keeps the same gap above the filter.
    expect(filter.top - identity.bottom, moreOrLessEquals(12, epsilon: 0.01));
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

  for (final (locale, list, declined, cancelled, summary) in const [
    (
      'en',
      'Closed (2)',
      'Declined',
      'Cancelled',
      '1 New · 0 Accepted · 2 Closed',
    ),
    ('ur', 'بند (2)', 'مسترد', 'منسوخ', '1 نئی · 0 قبول · 2 بند'),
  ]) {
    testWidgets('Closed holds declined and cancelled requests ($locale)', (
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
      expect(find.text(summary), findsOneWidget);
      expect(find.text(cancelled), findsNothing);

      await tapText(tester, list);

      expect(find.text(declined), findsOneWidget);
      expect(find.text(cancelled), findsOneWidget);
      expect(find.byType(EntryCard), findsNWidgets(3));
    });
  }

  testWidgets('the three filter labels keep one text size on a phone screen', (
    tester,
  ) async {
    const requests = [
      LawyerWorkItem(id: 'r1', title: 'emergency', status: 'sent'),
      LawyerWorkItem(id: 'r2', title: 'emergency', status: 'accepted'),
    ];
    for (final (locale, labels) in const [
      ('en', ['New (1)', 'Accepted (1)', 'Closed (0)']),
      ('ur', ['نیا (1)', 'قبول (1)', 'بند (0)']),
    ]) {
      await tester.pumpWidget(const SizedBox());
      await start(tester, items: requests, locale: Locale(locale));
      // The test phone: 720 x 1650 pixels at density 2, so the three
      // segments are too narrow for their labels.
      tester.view.physicalSize = const Size(720, 1650);
      tester.view.devicePixelRatio = 2;
      await tester.pump();

      final segments = find.byWidgetPredicate((w) => w is SegmentedButton);
      final heights = [
        for (final label in labels)
          tester
              .getRect(
                find.descendant(of: segments, matching: find.text(label)),
              )
              .height,
      ];
      for (final (index, height) in heights.indexed) {
        expect(
          height,
          moreOrLessEquals(heights.first, epsilon: 0.01),
          reason: '${labels[index]} in $locale',
        );
      }
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('the list waits for the Verified Advocate card, so the card '
      'never pushes it down', (tester) async {
    // The list is loaded; the profile behind the card is still on its way.
    profile.hold = Completer<void>();
    await start(tester, items: const []);

    expect(find.text('No requests yet'), findsNothing);
    expect(find.text('Verified Advocate'), findsNothing);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);

    profile.hold!.complete();
    await settle(tester);

    // Both arrive together, the card above the list.
    final identity = card(tester, 'Verified Advocate');
    final empty = tester.getRect(find.byType(HaqEmptyState));
    expect(empty.top - identity.bottom, moreOrLessEquals(12, epsilon: 0.01));
    expect(find.byType(LinearProgressIndicator), findsNothing);
  });

  testWidgets('when the profile cannot load, the list shows without the card', (
    tester,
  ) async {
    profile.error = StateError('network');
    await start(tester, items: const []);

    expect(find.text('Verified Advocate'), findsNothing);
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

    expect(find.text('Verified Advocate'), findsNothing);
    expect(find.text('No requests yet'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNothing);
  });
}
