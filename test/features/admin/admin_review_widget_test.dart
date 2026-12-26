import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/admin/data/supabase_verified_lawyers_repository.dart';
import 'package:haqsathi/app/haqsathi_app.dart';
import 'package:haqsathi/core/text/bidi_isolate.dart';
import 'package:haqsathi/features/account/data/supabase_account_status_repository.dart';
import 'package:haqsathi/features/account/domain/account_status.dart';
import 'package:haqsathi/features/admin/data/supabase_suspended_lawyers_repository.dart';
import 'package:haqsathi/features/admin/data/supabase_admin_review_repository.dart';
import 'package:haqsathi/features/admin/domain/admin_review.dart';
import 'package:haqsathi/features/auth/data/oauth_attempt_store.dart';
import 'package:haqsathi/features/auth/data/supabase_authentication_repository.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/nobody_verified.dart';
import '../../support/nobody_suspended.dart';
import '../../support/account_home.dart';
import '../../support/fake_oauth_attempt_store.dart';
import '../../support/profile_fakes.dart';
import 'admin_review_test.dart' show FakeReview;

void main() {
  testWidgets('approval requires explicit confirmation', (tester) async {
    final auth = FakeCitizenSession()
      ..status = const AccountStatus(
        role: AccountRole.admin,
        isActive: true,
        lawyerStatus: null,
        requiredConsentVersion: 'privacy-safety-v1',
        hasCurrentConsent: true,
      );
    final repo = FakeReview();
    addTearDown(() => auth.events.close());
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authenticationRepositoryProvider.overrideWithValue(auth),
          accountStatusRepositoryProvider.overrideWithValue(auth),
          oauthAttemptStoreProvider.overrideWithValue(FakeOAuthAttemptStore()),
          adminReviewRepositoryProvider.overrideWithValue(repo),
          verifiedLawyersRepositoryProvider.overrideWithValue(NobodyVerified()),
          suspendedLawyersRepositoryProvider.overrideWithValue(
            NobodySuspended(),
          ),
        ],
        child: const HaqSathiApp(),
      ),
    );
    await tester.pumpAndSettle();
    await openAccountHome(tester);
    await tester.tap(find.text('Lawyer verification'));
    await tester.pumpAndSettle();
    expect(find.text('City: Synthetic City'), findsOneWidget);
    expect(find.text('My city: Synthetic City'), findsNothing);
    // Design frame S12 without its checklist: the application does not ask for
    // what it would check.
    expect(find.text('Verify Advocate'), findsWidgets);
    expect(find.text('Review checklist'), findsNothing);
    expect(find.text('Not connected yet'), findsNothing);
    expect(find.textContaining('✓'), findsNothing);
    await tester.ensureVisible(find.text('Approve and publish profile'));
    await tester.tap(find.text('Approve and publish profile'));
    await tester.pumpAndSettle();
    expect(repo.calls, 0);
    expect(find.textContaining('independently verified'), findsOneWidget);
    await tester.tap(
      find.widgetWithText(FilledButton, 'Approve and publish profile').last,
    );
    await tester.pumpAndSettle();
    expect(repo.calls, 1);
  });
  testWidgets('an application without a name can only be rejected', (
    tester,
  ) async {
    final auth = FakeCitizenSession()
      ..status = const AccountStatus(
        role: AccountRole.admin,
        isActive: true,
        lawyerStatus: null,
        requiredConsentVersion: 'privacy-safety-v1',
        hasCurrentConsent: true,
      );
    final repo = FakeReview();
    repo.item = PendingApplication(
      id: 'applicant',
      license: 'ABC',
      council: 'Council',
      submittedAt: DateTime.utc(2026),
    );
    addTearDown(() => auth.events.close());
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authenticationRepositoryProvider.overrideWithValue(auth),
          accountStatusRepositoryProvider.overrideWithValue(auth),
          oauthAttemptStoreProvider.overrideWithValue(FakeOAuthAttemptStore()),
          adminReviewRepositoryProvider.overrideWithValue(repo),
          verifiedLawyersRepositoryProvider.overrideWithValue(NobodyVerified()),
          suspendedLawyersRepositoryProvider.overrideWithValue(
            NobodySuspended(),
          ),
        ],
        child: const HaqSathiApp(),
      ),
    );
    await tester.pumpAndSettle();
    await openAccountHome(tester);
    await tester.tap(find.text('Lawyer verification'));
    await tester.pumpAndSettle();
    expect(find.text('Name not provided'), findsOneWidget);
    expect(
      find.text(
        'Without a name this application cannot be approved. Reject it with a '
        'reason, so that the applicant can add the name.',
      ),
      findsOneWidget,
    );
    ButtonStyleButton button(String label) => tester.widget(
      find.ancestor(
        of: find.text(label),
        matching: find.bySubtype<ButtonStyleButton>(),
      ),
    );
    expect(button('Approve and publish profile').enabled, isFalse);
    expect(button('Reject with reason').enabled, isTrue);
  });
  testWidgets('narrow Urdu dark review screen is RTL and scrollable', (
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
    final auth = FakeCitizenSession()
      ..status = const AccountStatus(
        role: AccountRole.admin,
        isActive: true,
        lawyerStatus: null,
        requiredConsentVersion: 'privacy-safety-v1',
        hasCurrentConsent: true,
      );
    final repo = FakeReview();
    addTearDown(() => auth.events.close());
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authenticationRepositoryProvider.overrideWithValue(auth),
          accountStatusRepositoryProvider.overrideWithValue(auth),
          oauthAttemptStoreProvider.overrideWithValue(FakeOAuthAttemptStore()),
          adminReviewRepositoryProvider.overrideWithValue(repo),
          verifiedLawyersRepositoryProvider.overrideWithValue(NobodyVerified()),
          suspendedLawyersRepositoryProvider.overrideWithValue(
            NobodySuspended(),
          ),
        ],
        child: const HaqSathiApp(),
      ),
    );
    await tester.pumpAndSettle();
    await openAccountHome(tester);
    await tester.ensureVisible(find.text('وکیل کی تصدیق'));
    await tester.tap(find.text('وکیل کی تصدیق'));
    await tester.pumpAndSettle();
    final target = find.textContaining('ABC');
    expect(find.text('شہر: ${isolated('Synthetic City')}'), findsOneWidget);
    expect(Directionality.of(tester.element(target)), TextDirection.rtl);
    expect(Theme.of(tester.element(target)).brightness, Brightness.dark);
    await tester.ensureVisible(find.text('وجہ کے ساتھ مسترد کریں'));
    expect(tester.takeException(), isNull);
  });
  testWidgets('admin can review a rejection only after entering a reason', (
    tester,
  ) async {
    final auth = FakeCitizenSession()
      ..status = const AccountStatus(
        role: AccountRole.admin,
        isActive: true,
        lawyerStatus: null,
        requiredConsentVersion: 'privacy-safety-v1',
        hasCurrentConsent: true,
      );
    final repo = FakeReview();
    addTearDown(() => auth.events.close());
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authenticationRepositoryProvider.overrideWithValue(auth),
          accountStatusRepositoryProvider.overrideWithValue(auth),
          oauthAttemptStoreProvider.overrideWithValue(FakeOAuthAttemptStore()),
          adminReviewRepositoryProvider.overrideWithValue(repo),
          verifiedLawyersRepositoryProvider.overrideWithValue(NobodyVerified()),
          suspendedLawyersRepositoryProvider.overrideWithValue(
            NobodySuspended(),
          ),
        ],
        child: const HaqSathiApp(),
      ),
    );
    await tester.pumpAndSettle();
    await openAccountHome(tester);
    await tester.tap(find.text('Lawyer verification'));
    await tester.pumpAndSettle();
    expect(find.textContaining('ABC'), findsOneWidget);
    await tester.ensureVisible(find.text('Reject with reason'));
    await tester.tap(find.text('Reject with reason'));
    await tester.pumpAndSettle();
    expect(repo.calls, 0);
    await tester.enterText(find.byType(TextField), 'Synthetic reason');
    await tester.pump();
    await tester.tap(
      find.widgetWithText(FilledButton, 'Reject with reason').last,
    );
    await tester.pumpAndSettle();
    expect(repo.calls, 1);
  });

  testWidgets('a rejection that failed keeps its reason for the next try', (
    tester,
  ) async {
    final auth = FakeCitizenSession()
      ..status = const AccountStatus(
        role: AccountRole.admin,
        isActive: true,
        lawyerStatus: null,
        requiredConsentVersion: 'privacy-safety-v1',
        hasCurrentConsent: true,
      );
    final repo = FakeReview();
    addTearDown(() => auth.events.close());
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authenticationRepositoryProvider.overrideWithValue(auth),
          accountStatusRepositoryProvider.overrideWithValue(auth),
          oauthAttemptStoreProvider.overrideWithValue(FakeOAuthAttemptStore()),
          adminReviewRepositoryProvider.overrideWithValue(repo),
          verifiedLawyersRepositoryProvider.overrideWithValue(NobodyVerified()),
          suspendedLawyersRepositoryProvider.overrideWithValue(
            NobodySuspended(),
          ),
        ],
        child: const HaqSathiApp(),
      ),
    );
    await tester.pumpAndSettle();
    await openAccountHome(tester);
    await tester.tap(find.text('Lawyer verification'));
    await tester.pumpAndSettle();

    Future<void> openRejection() async {
      await tester.ensureVisible(find.text('Reject with reason'));
      await tester.tap(find.text('Reject with reason'));
      await tester.pumpAndSettle();
    }

    Future<void> reject() async {
      await tester.tap(
        find.widgetWithText(FilledButton, 'Reject with reason').last,
      );
      await tester.pumpAndSettle();
    }

    await openRejection();
    await tester.enterText(find.byType(TextField), 'Synthetic reason');
    await tester.pump();
    repo.fail = true;
    await reject();
    expect(find.textContaining('could not be confirmed'), findsOneWidget);

    repo.fail = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    await openRejection();
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      'Synthetic reason',
    );
    await reject();
    expect(repo.calls, 2);

    // Once it is done, the reason is not offered again.
    await openRejection();
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      isEmpty,
    );
  });
}
