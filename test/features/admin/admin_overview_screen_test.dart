import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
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
    expect(
      find.text('The reports service is not connected yet.'),
      findsOneWidget,
    );
    await tapText(tester, 'Open reports');

    expect(find.text('STUB /admin/reports'), findsOneWidget);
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
