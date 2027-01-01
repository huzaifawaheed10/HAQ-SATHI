import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/router/route_access.dart';
import 'package:haqsathi/features/account/domain/account_status.dart';
import 'package:haqsathi/features/notices/data/supabase_notices_repository.dart';
import 'package:haqsathi/features/notices/domain/notice.dart';
import 'package:haqsathi/features/profile/data/citizen_history_repository.dart';
import 'package:haqsathi/features/settings/presentation/settings_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fake_history.dart';
import '../../support/fake_notices.dart';
import '../../support/feature_test_harness.dart';
import '../../support/profile_fakes.dart';

AccountStatus _account({
  AccountRole role = AccountRole.citizen,
  LawyerApplicationStatus? lawyer,
}) => AccountStatus(
  role: role,
  isActive: true,
  lawyerStatus: lawyer,
  requiredConsentVersion: 'privacy-safety-v1',
  hasCurrentConsent: true,
);

final _lawyer = _account(
  role: AccountRole.lawyer,
  lawyer: LawyerApplicationStatus.verified,
);
final _admin = _account(role: AccountRole.admin);

const _request = SentRequest('Synthetic words', 'sent', id: 'r1');

SharedCase _case({bool withdrawn = false}) => SharedCase(
  title: 'Synthetic case',
  court: 'Synthetic court',
  stage: 'filed',
  progressPercent: 0,
  withdrawn: withdrawn,
);

void main() {
  late FakeCitizenSession auth;
  late FakeHistory history;
  late FakeNotices notices;
  setUp(() {
    auth = FakeCitizenSession();
    history = FakeHistory();
    notices = FakeNotices();
  });
  tearDown(() => auth.events.close());

  Future<void> open(
    WidgetTester tester, {
    AccountStatus? account,
    String language = 'en',
  }) async {
    auth.status = account ?? _account();
    final List<Override> overrides = [
      ...signedInOverrides(auth),
      noticesRepositoryProvider.overrideWithValue(notices),
      citizenHistoryRepositoryProvider.overrideWithValue(history),
    ];
    await pumpFeature(
      tester,
      locale: Locale(language),
      screen: const SettingsScreen(),
      overrides: overrides,
    );
  }

  final looks = ['Language', 'Text size', 'Dark mode'];
  final public = ['Ask Rights', 'Emergency Guide'];
  final everyone = [
    'Privacy policy',
    'Terms of use',
    'Sign out',
    'Delete my account',
  ];

  for (final (who, account, has, hasNot) in [
    (
      'a citizen',
      _account(),
      ['Notices', 'Your activity', 'Lawyer application', 'Blocked people'],
      // These are on My Profile and in the bottom bar.
      [...looks, ...public],
    ),
    (
      'a lawyer',
      _lawyer,
      [...looks, 'Notices', 'Blocked people', ...public],
      ['Your activity', 'Lawyer application'],
    ),
    (
      'an administrator',
      _admin,
      [...looks, ...public],
      ['Notices', 'Your activity', 'Lawyer application', 'Blocked people'],
    ),
  ]) {
    testWidgets('$who finds what the other pages do not show', (tester) async {
      await open(tester, account: account);

      for (final label in [...has, ...everyone]) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
      for (final label in hasNot) {
        expect(find.text(label), findsNothing, reason: label);
      }
      expect(
        find.textContaining('HaqSathi is not a government app'),
        findsOneWidget,
      );
    });
  }

  for (final (label, account, path) in [
    ('Notices', _account(), citizenNoticesPath),
    ('Notices', _lawyer, lawyerNoticesPath),
    ('Your activity', _account(), citizenHistoryPath),
    ('Lawyer application', _account(), lawyerApplicationStatusPath),
    ('Blocked people', _lawyer, blockedPeoplePath),
    ('Ask Rights', _admin, citizenRightsPath),
    ('Emergency Guide', _admin, citizenEmergencyPath),
    ('Privacy policy', _admin, privacyPolicyPath),
    ('Terms of use', _account(), termsPath),
  ]) {
    testWidgets('"$label" opens $path', (tester) async {
      await open(tester, account: account);
      await tapText(tester, label);
      await waitForMotion(tester);
      expect(find.text('STUB $path'), findsOneWidget);
    });
  }

  testWidgets('counts the new notices', (tester) async {
    notices.notices = [
      newNotice('n1', NoticeKind.updateShared),
      newNotice('n2', NoticeKind.requestAnswered),
    ];
    await open(tester);
    expect(find.text('2 new'), findsOneWidget);
  });

  testWidgets('says that there is no new notice', (tester) async {
    await open(tester);
    expect(find.text('Nothing new'), findsOneWidget);
  });

  testWidgets('notices that cannot be loaded are not "Nothing new"', (
    tester,
  ) async {
    notices.loadError = StateError('Synthetic');
    await open(tester, account: _lawyer);
    expect(find.text('Nothing new'), findsNothing);
    expect(find.text('Could not load'), findsOneWidget);
  });

  testWidgets('counts requests and the cases still shared', (tester) async {
    history.requests = const [_request, _request];
    history.cases = [_case(), _case(withdrawn: true)];
    await open(tester);
    expect(find.text('Requests: 2\u00A0· Shared cases: 1'), findsOneWidget);
  });

  testWidgets('the counts are in Urdu in the Urdu app', (tester) async {
    await open(tester, language: 'ur');
    expect(find.text('آپ کی سرگرمی'), findsOneWidget);
    expect(
      find.text('درخواستیں: 0\u00A0· شیئر کیے گئے کیس: 0'),
      findsOneWidget,
    );
  });

  testWidgets('counts that cannot be loaded say so', (tester) async {
    history.error = StateError('Synthetic');
    await open(tester);
    expect(find.text('Could not load'), findsOneWidget);
  });

  for (final (status, label) in [
    (null, 'Not applied yet'),
    (LawyerApplicationStatus.pending, 'Pending review'),
    (LawyerApplicationStatus.rejected, 'Rejected'),
  ]) {
    testWidgets('the lawyer application is "$label"', (tester) async {
      await open(tester, account: _account(lawyer: status));
      // One button for screen readers, with only its own text.
      expect(
        tester.getSemantics(find.text('Lawyer application')),
        isSemantics(
          label: 'Lawyer application\n$label',
          isButton: true,
          hasTapAction: true,
        ),
      );
    });
  }

  testWidgets('Sign out signs out', (tester) async {
    await open(tester);
    await tapText(tester, 'Sign out');
    expect(auth.signOuts, 1);
  });
}
