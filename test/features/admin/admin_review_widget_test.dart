import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/router/route_access.dart';
import 'package:haqsathi/core/text/bidi_isolate.dart';
import 'package:haqsathi/features/account/domain/account_status.dart';
import 'package:haqsathi/features/admin/data/supabase_admin_review_repository.dart';
import 'package:haqsathi/features/admin/domain/admin_review.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/app_harness.dart';
import 'admin_review_test.dart' show FakeReview;

const _admin = AccountStatus(
  role: AccountRole.admin,
  isActive: true,
  lawyerStatus: null,
  requiredConsentVersion: 'privacy-safety-v1',
  hasCurrentConsent: true,
);

/// One pixel, enough to see that a photo is shown.
final _photo = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGA'
  'WjR9awAAAABJRU5ErkJggg==',
);

PendingApplication _application({String? name, String? education}) =>
    PendingApplication(
      id: 'applicant',
      name: name,
      license: 'ABC',
      council: 'Council',
      city: 'Peshawar',
      education: education,
      areasEn: const ['Criminal', 'Family'],
      areasUr: const ['فوجداری', 'خاندانی'],
      barCardPath: 'applicant/photo.jpg',
      submittedAt: DateTime.utc(2026),
    );

/// The Lawyers tab, and the page of one application.
void main() {
  late FakeReview repo;
  setUp(() => repo = FakeReview());

  Future<RunningApp> open(WidgetTester tester) async {
    final app = await pumpApp(
      tester,
      account: _admin,
      overrides: [adminReviewRepositoryProvider.overrideWithValue(repo)],
    );
    await app.go(adminReviewPath);
    await app.tapText(repo.item.name ?? 'Name not provided');
    expect(app.path, adminApplicationPath);
    return app;
  }

  Future<void> tickBoth(RunningApp app) async {
    await app.tapText('Bar council listing found');
    await app.tapText('Courts and city match the profile');
  }

  bool enabled(WidgetTester tester, String label) => tester
      .widget<ButtonStyleButton>(
        find.ancestor(
          of: find.text(label),
          matching: find.bySubtype<ButtonStyleButton>(),
        ),
      )
      .enabled;

  testWidgets('an application shows what the applicant gave', (tester) async {
    repo.item = _application(
      name: 'Synthetic Applicant',
      education: 'LLB, Synthetic University',
    );
    await open(tester);

    expect(find.text('Verify Advocate'), findsOneWidget);
    expect(find.text('Pending'), findsOneWidget);
    // At the top of the page, and among what the applicant gave.
    expect(find.text('Synthetic Applicant'), findsOneWidget);
    expect(find.text('ABC'), findsNWidgets(2));
    expect(find.text('Verification Decision'), findsOneWidget);
    expect(find.text('Peshawar\u00A0· Criminal'), findsOneWidget);
    expect(
      find.text('LLB, Synthetic University\u00A0· Council'),
      findsOneWidget,
    );
    expect(find.text('No decisions yet.'), findsOneWidget);
  });

  testWidgets('approving needs the two checks and a confirmation', (
    tester,
  ) async {
    final app = await open(tester);

    await app.tapText('Approve & Publish Profile');
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.textContaining('then tick both'), findsOneWidget);

    await tickBoth(app);
    expect(find.textContaining('then tick both'), findsNothing);
    await app.tapText('Approve & Publish Profile');
    expect(repo.calls, 0);
    expect(find.textContaining('independently verified'), findsOneWidget);
    await app.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(FilledButton),
      ),
    );

    expect(repo.calls, 1);
  });

  testWidgets('an application without a name can only be rejected', (
    tester,
  ) async {
    repo.item = _application();
    await open(tester);

    expect(
      find.text(
        'Without a name this application cannot be approved. Reject it with a '
        'reason, so that the applicant can add the name.',
      ),
      findsOneWidget,
    );
    expect(enabled(tester, 'Approve & Publish Profile'), isFalse);
    expect(enabled(tester, 'Reject with Reason'), isTrue);
  });

  testWidgets('a rejection needs a reason, which the advocate reads', (
    tester,
  ) async {
    final app = await open(tester);
    await app.tapText('Reject with Reason');
    expect(repo.calls, 0);
    expect(find.textContaining('Write the reason first'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Synthetic reason');
    await tester.pump(const Duration(milliseconds: 500));
    await app.tapText('Reject with Reason');
    expect(repo.calls, 1);
  });

  testWidgets('a rejection that failed keeps its reason for the next try', (
    tester,
  ) async {
    final app = await open(tester);
    await tester.enterText(find.byType(TextField), 'Synthetic reason');
    await tester.pump(const Duration(milliseconds: 500));
    repo.fail = true;
    await app.tapText('Reject with Reason');
    expect(find.textContaining('could not be confirmed'), findsOneWidget);

    repo.fail = false;
    await app.tapText('Try again');
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      'Synthetic reason',
    );
    await app.tapText('Reject with Reason');
    expect(repo.calls, 2);
  });

  testWidgets('the photo of the bar card opens, or says that it failed', (
    tester,
  ) async {
    repo.item = _application(name: 'Synthetic Applicant');
    final app = await open(tester);
    await app.tapText('View');
    expect(
      find.text('The photo could not be loaded. Try again.'),
      findsOneWidget,
    );
    await app.tapText('Close');

    repo.photo = _photo;
    await app.tapText('View');
    expect(find.byType(Image), findsWidgets);
    expect(find.textContaining('could not be loaded'), findsNothing);
  });

  testWidgets('without a photo the page says so', (tester) async {
    await open(tester);
    expect(find.text('No photo of the bar card'), findsOneWidget);
    expect(find.text('View'), findsNothing);
  });

  testWidgets('recent decisions name the advocate and the reason', (
    tester,
  ) async {
    repo.decided = [
      (
        name: 'Synthetic A',
        approved: true,
        reason: null,
        at: DateTime.utc(2026),
      ),
      (
        name: 'Synthetic B',
        approved: false,
        reason: 'Not on the roll',
        at: DateTime.utc(2026),
      ),
    ];
    await open(tester);
    expect(find.text(isolated('Synthetic A')), findsOneWidget);
    expect(find.text('Approved'), findsOneWidget);
    expect(
      find.text('Rejected: ${isolated('Not on the roll')}'),
      findsOneWidget,
    );
  });

  testWidgets('an application that is gone says so', (tester) async {
    final app = await open(tester);
    await app.go('$adminApplicationPath?id=other');
    expect(find.textContaining('no longer waiting'), findsOneWidget);
    await app.tapText('Queue');
    expect(app.path, adminReviewPath);
  });
}
