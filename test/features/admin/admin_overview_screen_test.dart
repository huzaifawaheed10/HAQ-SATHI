import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/widgets/entry_page.dart';
import 'package:haqsathi/app/widgets/feedback_states.dart';
import 'package:haqsathi/core/text/bidi_isolate.dart';
import 'package:haqsathi/features/admin/data/supabase_admin_activity_repository.dart';
import 'package:haqsathi/features/admin/data/supabase_admin_overview_repository.dart';
import 'package:haqsathi/features/admin/data/supabase_admin_review_repository.dart';
import 'package:haqsathi/features/admin/domain/admin_activity.dart';
import 'package:haqsathi/features/admin/domain/admin_overview.dart';
import 'package:haqsathi/features/admin/domain/admin_review.dart';
import 'package:haqsathi/features/admin/presentation/admin_overview_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/feature_test_harness.dart';
import '../../support/profile_fakes.dart';

class FakeLicenses implements AdminReviewRepository {
  Completer<List<PendingApplication>>? hold;
  Object? error;
  List<PendingApplication> items = const [];

  /// How many applications were rejected.
  int rejected = 0;

  @override
  Future<int> rejectedCount(String userId) async => rejected;

  @override
  Future<List<PendingApplication>> pending(String userId) async {
    if (error case final failure?) throw failure;
    return hold == null ? items : hold!.future;
  }

  @override
  Future<void> decide(
    String userId,
    PendingApplication application, {
    required bool approve,
    String? reason,
  }) async {}
}

class FakeActivity implements AdminActivityRepository {
  Object? error;
  List<AuditEvent> events = const [];

  @override
  Future<List<AuditEvent>> recent(String adminId) async {
    if (error case final failure?) throw failure;
    return events;
  }
}

class FakeOverview implements AdminOverviewRepository {
  Object? error;

  /// Null while the server does not have the function.
  AdminOverviewCounts? figures;
  List<ArticleOpenings>? openings;
  int loads = 0;

  @override
  Future<List<ArticleOpenings>?> articleOpenings(String adminId) async =>
      openings;

  @override
  Future<AdminOverviewCounts?> counts(String adminId) async {
    loads++;
    if (error case final failure?) throw failure;
    return figures;
  }
}

const _figures = AdminOverviewCounts(
  openReports: 7,
  verifiedLawyers: 18,
  lawyersByCity: [
    (city: 'Peshawar', lawyers: 12),
    (city: 'Islamabad', lawyers: 5),
    (city: null, lawyers: 1),
  ],
  requestsByStatus: {
    RequestStatus.sent: 24,
    RequestStatus.accepted: 61,
    RequestStatus.declined: 9,
    RequestStatus.cancelled: 3,
  },
);

PendingApplication _application(String id) => PendingApplication(
  id: id,
  license: 'LIC-$id',
  council: 'Council',
  submittedAt: DateTime.utc(2026),
);

AuditEvent _event(String id, String action, {String? reason}) => AuditEvent(
  id: id,
  action: action,
  targetType: 'lawyer',
  occurredAt: DateTime.utc(2026, 12, 20, 9),
  reason: reason,
);

void main() {
  late FakeCitizenSession auth;
  late FakeLicenses licenses;
  late FakeActivity activity;
  late FakeOverview overview;

  setUp(() {
    auth = FakeCitizenSession();
    licenses = FakeLicenses();
    activity = FakeActivity();
    overview = FakeOverview();
  });
  tearDown(() => auth.events.close());

  Future<void> start(
    WidgetTester tester, {
    Locale locale = const Locale('en'),
  }) => pumpFeature(
    tester,
    screen: const AdminOverviewScreen(),
    locale: locale,
    overrides: [
      ...signedInOverrides(auth),
      adminReviewRepositoryProvider.overrideWithValue(licenses),
      adminActivityRepositoryProvider.overrideWithValue(activity),
      adminOverviewRepositoryProvider.overrideWithValue(overview),
    ],
  );

  /// The texts of the card with [label] as its heading, from top to bottom.
  List<String?> card(WidgetTester tester, String label) => [
    for (final text in tester.widgetList<Text>(
      find.descendant(
        of: find.ancestor(
          of: find.text(label),
          matching: find.byType(EntryCard),
        ),
        matching: find.byType(Text),
      ),
    ))
      text.data,
  ];

  testWidgets('the header is the branded Admin Console heading', (
    tester,
  ) async {
    await start(tester);

    expect(find.text('Admin Console'), findsWidgets);
    expect(find.text('Super Admin'), findsNothing);
  });

  testWidgets('the rejected lawyers are counted', (tester) async {
    licenses.rejected = 4;
    await start(tester);

    expect(card(tester, 'Rejected lawyers'), ['Rejected lawyers', '4']);
  });

  testWidgets('loading shows progress in the pending licences card', (
    tester,
  ) async {
    licenses.hold = Completer<List<PendingApplication>>();
    await start(tester);

    expect(find.text('Lawyers pending'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsWidgets);
  });

  testWidgets('no pending licences shows zero', (tester) async {
    await start(tester);

    expect(card(tester, 'Lawyers pending'), ['Lawyers pending', '0']);
    expect(find.text('No recent activity.'), findsOneWidget);
  });

  testWidgets('a real error is not reported as not connected', (tester) async {
    licenses.error = StateError('network');
    await start(tester);

    expect(find.text('Could not load'), findsOneWidget);
  });

  testWidgets('while the server has no figures they say not connected yet', (
    tester,
  ) async {
    await start(tester);

    expect(find.text('Could not load'), findsNothing);

    for (final label in const [
      'Open reports',
      'Verified lawyers',
      'Verified lawyers by city',
      'Requests by status',
      'Most opened articles, last 30 days',
    ]) {
      expect(find.text(label), findsOneWidget);
    }
    // Five figures on this tab, each with the note.
    expect(find.text('Not connected yet'), findsNWidgets(5));
    // Questions are not saved, so nothing about them is shown.
    expect(find.textContaining('Questions'), findsNothing);
    expect(find.text('Cases this month'), findsNothing);
  });

  testWidgets('the figures are shown once the server has them', (tester) async {
    overview.figures = _figures;
    await start(tester);

    expect(card(tester, 'Open reports'), ['Open reports', '7']);
    expect(card(tester, 'Verified lawyers'), ['Verified lawyers', '18']);
    expect(card(tester, 'Verified lawyers by city'), [
      'Verified lawyers by city',
      ...['Peshawar', '12'],
      ...['Islamabad', '5'],
      ...['No city set', '1'],
    ]);
    expect(card(tester, 'Requests by status'), [
      'Requests by status',
      ...['Sent', '24'],
      ...['Accepted', '61'],
      ...['Declined', '9'],
      ...['Cancelled', '3'],
    ]);
    // The server does not count the openings yet.
    const opened = 'Most opened articles, last 30 days';
    expect(card(tester, opened), [opened, 'Not connected yet']);
    expect(find.text('Not connected yet'), findsOneWidget);
  });

  testWidgets('the articles that were opened most are listed', (tester) async {
    overview.figures = _figures;
    overview.openings = const [
      (article: '10', openings: 41),
      (article: '10A', openings: 5),
    ];
    await start(tester);

    const opened = 'Most opened articles, last 30 days';
    expect(card(tester, opened), [
      opened,
      ...['Article 10', '41'],
      ...['Article 10A', '5'],
    ]);
  });

  testWidgets('no article may have been opened often enough', (tester) async {
    overview.figures = _figures;
    overview.openings = const [];
    await start(tester);

    expect(
      find.text('No article has been opened five times yet.'),
      findsOneWidget,
    );
  });

  testWidgets('without a verified lawyer the city card says 0', (tester) async {
    overview.figures = const AdminOverviewCounts(
      openReports: 0,
      verifiedLawyers: 0,
      lawyersByCity: [],
      requestsByStatus: {RequestStatus.sent: 0},
    );
    await start(tester);

    expect(card(tester, 'Verified lawyers by city'), [
      'Verified lawyers by city',
      '0',
    ]);
  });

  testWidgets('figures that fail to load are not called not connected', (
    tester,
  ) async {
    overview.error = StateError('network');
    await start(tester);

    // The four figures; most searched articles still has no source.
    expect(find.text('Could not load'), findsNWidgets(4));
    expect(find.text('Not connected yet'), findsOneWidget);
  });

  const figuresFailed =
      'Some figures could not be loaded. Check your connection and try again.';

  testWidgets('figures that failed to load can be loaded again', (
    tester,
  ) async {
    licenses.error = overview.error = StateError('network');
    await start(tester);
    expect(find.text(figuresFailed), findsOneWidget);

    licenses
      ..error = null
      ..items = [_application('a')];
    overview
      ..error = null
      ..figures = _figures;
    await tapText(tester, 'Try again');

    expect(find.text(figuresFailed), findsNothing);
    expect(find.text('Could not load'), findsNothing);
    expect(card(tester, 'Lawyers pending'), ['Lawyers pending', '1']);
    expect(card(tester, 'Open reports'), ['Open reports', '7']);
  });

  testWidgets('the licences to review can be counted again', (tester) async {
    licenses.error = StateError('network');
    await start(tester);
    await tapText(tester, 'Licenses');
    expect(find.text(figuresFailed), findsOneWidget);

    licenses
      ..error = null
      ..items = [_application('a')];
    await tapText(tester, 'Try again');

    expect(find.text(figuresFailed), findsNothing);
    expect(find.text('Could not load'), findsNothing);
  });

  testWidgets('a figure that loads again shows progress, not its failure', (
    tester,
  ) async {
    licenses.error = StateError('network');
    await start(tester);

    licenses
      ..error = null
      ..hold = Completer<List<PendingApplication>>();
    await tester.tap(find.text('Try again'));
    await tester.pump();

    expect(find.text('Could not load'), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsWidgets);
  });

  testWidgets('pulling down reads the figures again', (tester) async {
    await start(tester);
    expect(overview.loads, 1);

    overview.figures = _figures;
    await tester.fling(
      find.text('Lawyers pending'),
      const Offset(0, 600),
      1000,
    );
    await tester.pumpAndSettle();

    expect(overview.loads, 2);
    expect(card(tester, 'Open reports'), ['Open reports', '7']);
  });

  testWidgets('the figures are labelled in Urdu', (tester) async {
    overview.figures = _figures;
    await start(tester, locale: const Locale('ur'));

    expect(card(tester, 'درخواستیں بذریعہ حیثیت'), [
      'درخواستیں بذریعہ حیثیت',
      ...['بھیجی گئی', '24'],
      ...['قبول شدہ', '61'],
      ...['مسترد', '9'],
      ...['منسوخ', '3'],
    ]);
    expect(find.text('شہر منتخب نہیں'), findsOneWidget);
  });

  testWidgets('Licenses says so when its count cannot be loaded', (
    tester,
  ) async {
    licenses.error = StateError('network');
    await start(tester);
    await tapText(tester, 'Licenses');

    expect(find.text('Loading applications'), findsNothing);
    expect(find.text('Could not load'), findsOneWidget);
  });

  testWidgets('success counts pending licences', (tester) async {
    licenses.items = [_application('a'), _application('b')];
    await start(tester);

    expect(find.text('2'), findsOneWidget);
  });

  testWidgets('recent activity lists real audit rows with their reason', (
    tester,
  ) async {
    activity.events = [
      _event('e1', 'suspend_lawyer', reason: 'Fee dispute'),
      _event('e2', 'reinstate_lawyer'),
    ];
    await start(tester);

    expect(find.text('suspend lawyer'), findsOneWidget);
    expect(find.text(isolated('Fee dispute')), findsOneWidget);
    expect(find.text('reinstate lawyer'), findsOneWidget);
  });

  group('activity labels', () {
    // Every action the server writes to the audit log.
    final events = [
      _event('e1', 'lawyer_application_approve'),
      _event('e2', 'lawyer_application_reject'),
      _event('e3', 'lawyer_suspended', reason: 'Fee dispute'),
      _event('e4', 'lawyer_reinstated'),
      _event('e5', 'report_dismissed'),
      _event('e6', 'report_resolved_action_taken'),
    ];

    testWidgets('each server action is said in words', (tester) async {
      activity.events = events;
      await start(tester);

      for (final label in const [
        'Approved a lawyer application',
        'Rejected a lawyer application',
        'Suspended a lawyer',
        'Reinstated a lawyer',
        'Dismissed a report',
        'Took action on a report',
      ]) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
      expect(find.text('lawyer application approve'), findsNothing);
      expect(find.text('report resolved action taken'), findsNothing);
      expect(find.text(isolated('Fee dispute')), findsOneWidget);
    });

    testWidgets('in Urdu, each server action is said in Urdu', (tester) async {
      activity.events = events;
      await start(tester, locale: const Locale('ur'));

      for (final label in const [
        'وکیل کی ایک درخواست منظور کی',
        'وکیل کی ایک درخواست مسترد کی',
        'ایک وکیل کو معطل کیا',
        'ایک وکیل کو بحال کیا',
        'ایک رپورٹ خارج کی',
        'ایک رپورٹ پر کارروائی کی',
      ]) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
    });

    testWidgets('in Urdu, the empty and error messages read as Urdu', (
      tester,
    ) async {
      await start(tester, locale: const Locale('ur'));
      expect(find.text('ابھی کوئی سرگرمی نہیں۔'), findsOneWidget);

      activity.error = StateError('network');
      await tester.pumpWidget(const SizedBox());
      await start(tester, locale: const Locale('ur'));
      expect(
        find.text('سرگرمی لوڈ نہیں ہو سکی۔ دوبارہ کوشش کریں۔'),
        findsOneWidget,
      );
    });
  });

  testWidgets('the four tab labels keep one text size on a phone screen', (
    tester,
  ) async {
    for (final (locale, labels) in const [
      ('en', ['Overview', 'Licenses', 'Reports', 'Content']),
      ('ur', ['جائزہ', 'لائسنس', 'رپورٹس', 'مواد']),
    ]) {
      await tester.pumpWidget(const SizedBox());
      await start(tester, locale: Locale(locale));
      // The test phone: 720 x 1650 pixels at density 2, so the four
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

  testWidgets('an activity failure shows the error state, not rows', (
    tester,
  ) async {
    activity.error = StateError('network');
    await start(tester);

    expect(
      find.text('Activity could not be loaded. Try again.'),
      findsOneWidget,
    );
    expect(find.text('No recent activity.'), findsNothing);
  });

  testWidgets('an activity log that failed to load can be loaded again', (
    tester,
  ) async {
    activity.error = StateError('network');
    await start(tester);
    expect(find.text(figuresFailed), findsNothing);

    activity
      ..error = null
      ..events = [_event('1', 'lawyer_suspended')];
    await tapText(tester, 'Try again');

    expect(find.text('Suspended a lawyer'), findsOneWidget);
    expect(find.text('Activity could not be loaded. Try again.'), findsNothing);
  });

  testWidgets('the Reports segment links to Reports', (tester) async {
    await start(tester);

    await tapText(tester, 'Reports');
    await tapText(tester, 'Open reports');

    expect(find.text('STUB /admin/reports'), findsOneWidget);
  });

  testWidgets('the Reports segment says what the reports screen does', (
    tester,
  ) async {
    for (final (locale, tab, text) in [
      (
        'en',
        'Reports',
        'See reports from citizens. You can dismiss a report or suspend the '
            'lawyer.',
      ),
      (
        'ur',
        'رپورٹس',
        'شہریوں کی رپورٹس دیکھیں۔ آپ رپورٹ خارج کر سکتے ہیں یا وکیل کو معطل '
            'کر سکتے ہیں۔',
      ),
    ]) {
      await start(tester, locale: Locale(locale));
      await tapText(tester, tab);

      expect(find.text(text), findsOneWidget);
      // Reports are connected, so nothing on this tab says otherwise.
      expect(find.byType(HaqNotConnectedNote), findsNothing);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('the Licenses segment links to licence review', (tester) async {
    licenses.items = [_application('a')];
    await start(tester);

    await tapText(tester, 'Licenses');
    expect(find.text('1 application pending'), findsOneWidget);
    await tapText(tester, 'Open licence review');

    expect(find.text('STUB /admin/lawyer-applications'), findsOneWidget);
  });

  testWidgets('the Licenses count is singular for 1 and plural for 2', (
    tester,
  ) async {
    for (final (count, locale, tab, text) in [
      (1, 'en', 'Licenses', '1 application pending'),
      (2, 'en', 'Licenses', '2 applications pending'),
      (1, 'ur', 'لائسنس', '1 درخواست زیرِ جائزہ'),
      (2, 'ur', 'لائسنس', '2 درخواستیں زیرِ جائزہ'),
    ]) {
      licenses.items = [for (var i = 0; i < count; i++) _application('$i')];
      // A fresh app each time, so the count is read again.
      await tester.pumpWidget(const SizedBox());
      await start(tester, locale: Locale(locale));
      await tapText(tester, tab);

      expect(find.text(text), findsOneWidget, reason: '$count in $locale');
    }
  });
}
