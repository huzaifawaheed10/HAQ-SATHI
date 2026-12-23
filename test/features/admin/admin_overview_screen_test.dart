import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/widgets/feedback_states.dart';
import 'package:haqsathi/features/admin/data/supabase_admin_activity_repository.dart';
import 'package:haqsathi/features/admin/data/supabase_admin_review_repository.dart';
import 'package:haqsathi/features/admin/domain/admin_activity.dart';
import 'package:haqsathi/features/admin/domain/admin_review.dart';
import 'package:haqsathi/features/admin/presentation/admin_overview_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/feature_test_harness.dart';
import '../../support/profile_fakes.dart';

class FakeLicenses implements AdminReviewRepository {
  Completer<List<PendingApplication>>? hold;
  Object? error;
  List<PendingApplication> items = const [];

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

  setUp(() {
    auth = FakeCitizenSession();
    licenses = FakeLicenses();
    activity = FakeActivity();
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
    ],
  );

  testWidgets('the header is the branded Admin Console heading', (
    tester,
  ) async {
    await start(tester);

    expect(find.text('Admin Console'), findsWidgets);
    expect(find.text('Super Admin'), findsNothing);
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

    expect(find.text('0'), findsOneWidget);
    expect(find.text('No recent activity.'), findsOneWidget);
  });

  testWidgets('a real error is not reported as not connected', (tester) async {
    licenses.error = StateError('network');
    await start(tester);

    expect(find.text('Could not load'), findsOneWidget);
  });

  testWidgets('figures without a source say not connected yet', (tester) async {
    await start(tester);

    for (final label in const [
      'Open reports',
      'Verified lawyers',
      'Verified lawyers by city',
      'Questions asked',
      'Questions this week',
      'Requests by status',
      'Most searched articles',
    ]) {
      expect(find.text(label), findsOneWidget);
    }
    // Seven figures on this tab, each with the note.
    expect(find.text('Not connected yet'), findsNWidgets(7));
    expect(find.text('Cases this month'), findsNothing);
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
    expect(find.text('Fee dispute'), findsOneWidget);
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
      expect(find.text('Fee dispute'), findsOneWidget);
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
