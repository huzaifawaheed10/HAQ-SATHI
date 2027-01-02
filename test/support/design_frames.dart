import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart'
    show ConsumerWidget, ProviderScope, WidgetRef;
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/rights/presentation/bookshelf.dart';
import 'package:haqsathi/core/theme/haq_icons.dart';
import 'package:haqsathi/app/widgets/haq_controls.dart';
import 'package:haqsathi/app/widgets/haq_parts.dart' show LinkedText;
import 'package:haqsathi/features/admin/data/supabase_verified_lawyers_repository.dart';
import 'package:haqsathi/features/admin/domain/verified_lawyer.dart';
import 'package:haqsathi/app/connectivity/connectivity_status.dart';
import 'package:haqsathi/app/router/app_router.dart';
import 'package:haqsathi/core/platform/external_app.dart';
import 'package:haqsathi/core/platform/phone_location.dart';
import 'package:haqsathi/core/platform/speech_input.dart';
import 'package:haqsathi/core/platform/voice.dart';
import 'package:haqsathi/features/account/data/supabase_account_status_repository.dart';
import 'package:haqsathi/features/account/domain/account_status.dart';
import 'package:haqsathi/features/account/presentation/account_screen.dart';
import 'package:haqsathi/features/account/presentation/consent_screen.dart';
import 'package:haqsathi/features/admin/data/former_suspensions_repository.dart';
import 'package:haqsathi/features/admin/data/report_moderation_repository.dart';
import 'package:haqsathi/features/admin/data/supabase_admin_activity_repository.dart';
import 'package:haqsathi/features/admin/data/supabase_admin_overview_repository.dart';
import 'package:haqsathi/features/admin/data/supabase_admin_review_repository.dart';
import 'package:haqsathi/features/admin/domain/admin_activity.dart';
import 'package:haqsathi/features/admin/domain/admin_overview.dart';
import 'package:haqsathi/features/admin/domain/admin_review.dart';
import 'package:haqsathi/features/admin/data/supabase_suspended_lawyers_repository.dart';
import 'package:haqsathi/features/admin/domain/report_moderation.dart';
import 'package:haqsathi/features/admin/domain/suspended_lawyer.dart';
import 'package:haqsathi/features/admin/presentation/admin_application_screen.dart';
import 'package:haqsathi/features/admin/presentation/admin_content_screen.dart';
import 'package:haqsathi/features/admin/presentation/admin_overview_screen.dart';
import 'package:haqsathi/features/admin/presentation/admin_reports_screen.dart';
import 'package:haqsathi/features/admin/presentation/admin_review_screen.dart';
import 'package:haqsathi/features/auth/data/oauth_attempt_store.dart';
import 'package:haqsathi/features/auth/data/supabase_authentication_repository.dart';
import 'package:haqsathi/features/auth/data/supabase_email_sign_in_repository.dart';
import 'package:haqsathi/features/auth/domain/authentication_repository.dart';
import 'package:haqsathi/features/auth/presentation/authentication_screen.dart';
import 'package:haqsathi/features/cases/data/case_progress_repository.dart';
import 'package:haqsathi/features/cases/domain/case_fee.dart';
import 'package:haqsathi/features/cases/domain/case_progress.dart'
    hide CaseUpdate;
import 'package:haqsathi/features/contacts/domain/contact_state.dart';
import 'package:haqsathi/features/cases/domain/case_progress.dart'
    as progress
    show CaseUpdate;
import 'package:haqsathi/features/cases/presentation/new_case_screen.dart';
import 'package:haqsathi/features/discovery/data/consultation_repository.dart';
import 'package:haqsathi/features/discovery/data/report_repository.dart';
import 'package:haqsathi/features/discovery/data/saved_filters.dart';
import 'package:haqsathi/features/discovery/data/supabase_lawyer_directory_repository.dart';
import 'package:haqsathi/features/discovery/domain/lawyer_directory.dart';
import 'package:haqsathi/features/discovery/domain/lawyer_search.dart';
import 'package:haqsathi/features/discovery/presentation/consultation_request_screen.dart';
import 'package:haqsathi/features/discovery/presentation/lawyer_directory_screen.dart';
import 'package:haqsathi/features/discovery/presentation/lawyer_filters_screen.dart';
import 'package:haqsathi/features/discovery/presentation/lawyer_portfolio_screen.dart';
import 'package:haqsathi/features/discovery/presentation/lawyer_search_controller.dart';
import 'package:haqsathi/features/discovery/presentation/nearby_lawyers_screen.dart';
import 'package:haqsathi/features/discovery/presentation/report_lawyer_screen.dart';
import 'package:haqsathi/features/discovery/presentation/request_sent_screen.dart';
import 'package:haqsathi/features/earnings/data/earnings_repository.dart';
import 'package:haqsathi/features/earnings/domain/earnings.dart';
import 'package:haqsathi/features/earnings/presentation/earnings_screen.dart';
import 'package:haqsathi/features/emergency/data/helpline_repository.dart';
import 'package:haqsathi/features/emergency/domain/helpline.dart';
import 'package:haqsathi/features/emergency/presentation/emergency_guide_screen.dart';
import 'package:haqsathi/features/lawyer_application/data/supabase_lawyer_application_repository.dart';
import 'package:haqsathi/features/lawyer_application/domain/lawyer_application.dart';
import 'package:haqsathi/features/lawyer_application/presentation/lawyer_application_screen.dart';
import 'package:haqsathi/features/lawyer_application/presentation/lawyer_application_status_screen.dart';
import 'package:haqsathi/features/lawyer_profile/data/lawyer_work_repository.dart';
import 'package:haqsathi/features/lawyer_profile/data/supabase_lawyer_profile_repository.dart';
import 'package:haqsathi/features/lawyer_profile/domain/lawyer_profile.dart';
import 'package:haqsathi/features/lawyer_profile/presentation/lawyer_profile_screen.dart';
import 'package:haqsathi/features/lawyer_profile/presentation/lawyer_work_screen.dart';
import 'package:haqsathi/features/notices/data/supabase_notices_repository.dart';
import 'package:haqsathi/features/notices/domain/notice.dart';
import 'package:haqsathi/features/notices/presentation/notices_screen.dart';
import 'package:haqsathi/features/phone_sharing/data/supabase_phone_sharing_repository.dart';
import 'package:haqsathi/features/profile/data/citizen_history_repository.dart';
import 'package:haqsathi/features/profile/data/supabase_citizen_profile_repository.dart';
import 'package:haqsathi/features/profile/domain/citizen_profile.dart';
import 'package:haqsathi/features/profile/presentation/citizen_history_screen.dart';
import 'package:haqsathi/features/profile/presentation/citizen_profile_screen.dart';
import 'package:haqsathi/features/rights/data/article_review_repository.dart';
import 'package:haqsathi/features/rights/data/phone_read_aloud.dart';
import 'package:haqsathi/features/rights/data/question_repository.dart';
import 'package:haqsathi/features/rights/domain/article_review.dart';
import 'package:haqsathi/features/rights/domain/asked_question.dart';
import 'package:haqsathi/features/rights/domain/read_aloud.dart';
import 'package:haqsathi/features/rights/data/bundled_rights_content_repository.dart';
import 'package:haqsathi/features/rights/domain/rights_article.dart';
import 'package:haqsathi/features/rights/presentation/ask_rights_screen.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_directory.dart' hide FakeDirectory;
import 'fake_email_sign_in.dart';
import 'fake_history.dart';
import 'fake_network.dart';
import 'fake_notices.dart';
import 'fake_oauth_attempt_store.dart';
import 'fake_phone.dart';
import 'fake_phone_sign_in.dart';
import 'fake_phone_sharing.dart';
import 'fake_voice.dart';
import 'fake_questions.dart';
import 'memory_preferences.dart';
import 'feature_test_harness.dart';
import 'nobody_suspended.dart';
import 'profile_fakes.dart';

import 'package:haqsathi/features/account/data/account_deletion_repository.dart';
import 'package:haqsathi/features/account/data/citizen_suspension_repository.dart';
import 'package:haqsathi/features/account/data/suspension_reason_repository.dart';
import 'package:haqsathi/features/account/presentation/consent_text_screen.dart';
import 'package:haqsathi/features/auth/domain/authentication_failure.dart';
import 'package:haqsathi/features/auth/presentation/authentication_controller.dart';
import 'package:haqsathi/features/auth/presentation/authentication_state.dart';
import 'package:haqsathi/features/auth/presentation/code_field.dart';
import 'package:haqsathi/features/profile/presentation/about_you_screen.dart';
import 'package:haqsathi/features/safety/data/safety_repository.dart';
import 'package:haqsathi/features/safety/domain/safety.dart';
import 'package:haqsathi/features/safety/presentation/blocked_people_screen.dart';
import 'package:haqsathi/features/admin/data/citizen_moderation_repository.dart';
import 'package:haqsathi/features/cases/data/voice_note_repository.dart';
import 'package:haqsathi/features/cases/domain/voice_note.dart';
import 'package:haqsathi/features/legal/presentation/privacy_policy_screen.dart';
import 'package:haqsathi/features/legal/presentation/terms_screen.dart';
import 'package:haqsathi/features/settings/presentation/settings_screen.dart';

export 'app_fonts.dart';

part 'more_views.dart';

/// One frame of the design file and the screen of the app that stands for it,
/// filled with synthetic data. Nothing here reaches a backend.
final class DesignFrame {
  const DesignFrame(
    this.name,
    this.screen, {
    this.account = eligibleCitizen,
    this.overrides = _none,
    this.open,
    this.fromMaterial = false,
  });

  /// Its number and name in docs/PRD.md, section 11.
  final String name;

  /// Drawn by Material itself, such as its calendar, so its gaps and its tap
  /// targets are not the app's.
  final bool fromMaterial;
  final Widget screen;

  /// Who is signed in; null shows the screen signed out.
  final AccountStatus? account;
  final List<Override> Function() overrides;

  /// Reaches the frame from the screen, for example by opening a sheet.
  final Future<void> Function(WidgetTester tester)? open;

  static List<Override> _none() => const [];

  /// Shows the frame with its data loaded. Without a [window] that sets it, the
  /// caller sets the size afterwards.
  Future<void> pump(
    WidgetTester tester, {
    required Locale locale,
    bool dark = false,
    VoidCallback? window,
  }) async {
    final session = FakeCitizenSession();
    addTearDown(session.events.close);
    if (account case final account?) session.status = account;
    await pumpFeature(
      tester,
      screen: screen,
      locale: locale,
      dark: dark,
      window: window,
      overrides: [
        if (account == null) ...[
          authenticationRepositoryProvider.overrideWithValue(_SignedOut()),
          accountStatusRepositoryProvider.overrideWithValue(session),
          oauthAttemptStoreProvider.overrideWithValue(FakeOAuthAttemptStore()),
        ] else
          ...signedInOverrides(session),
        ...overrides(),
      ],
    );
    await settle(tester);
    if (open case final open?) {
      await open(tester);
      // Until every button stands still.
      await settle(tester);
    }
  }
}

/// The day on which the pickers of New Case open: a Thursday in August, which
/// has the longest name of all dates in Urdu.
DateTime longestDate() => DateTime(2029, 8, 30, 22, 48);

/// Data for every screen at once, for tests that walk through the whole app.
/// An override in [replacedBy] takes the place of the one for its provider.
List<Override> appData({List<Override> replacedBy = const []}) {
  final directory = _Directory(_lawyers);
  final all = [
    ..._directory(directory),
    ..._rights(online: true),
    helplineRepositoryProvider.overrideWithValue(_Helplines()),
    phoneLocationProvider.overrideWithValue(FakeLocation()),
    ..._adminData(_figures),
    citizenHistoryRepositoryProvider.overrideWithValue(_sharedCase()),
    consultationRepositoryProvider.overrideWithValue(_Consultation()),
    reportAttemptStoreProvider.overrideWithValue(_NoReportAttempt()),
    lawyerApplicationRepositoryProvider.overrideWithValue(_Applications(null)),
    lawyerWorkRepositoryProvider.overrideWithValue(_Work(_requests, _cases)),
    lawyerProfileRepositoryProvider.overrideWithValue(_LawyerProfile()),
    caseProgressRepositoryProvider.overrideWithValue(_Progress()),
    earningsRepositoryProvider.overrideWithValue(_Earnings()),
    _phoneSharing(),
    noticesRepositoryProvider.overrideWithValue(FakeNotices()),
  ];
  return [
    for (final override in all)
      if (!replacedBy.any((other) => _sameProvider(override, other))) override,
    ...replacedBy,
  ];
}

/// Riverpod refuses two overrides of one provider. An override names its
/// provider first, then what takes its place.
bool _sameProvider(Override a, Override b) =>
    '$a'.split('.override').first == '$b'.split('.override').first;

final designFrames = <DesignFrame>[
  DesignFrame(
    'S01 Sign Up',
    const AuthenticationScreen(),
    account: null,
    overrides: () => FakePhoneSignIn().overrides(ways: waysWithPhone),
  ),
  const DesignFrame(
    'S02 Consent',
    ConsentScreen(),
    account: AccountStatus(
      role: AccountRole.citizen,
      isActive: true,
      lawyerStatus: null,
      requiredConsentVersion: 'privacy-safety-v1',
      hasCurrentConsent: false,
    ),
  ),
  DesignFrame(
    'S03 Lawyer Requests',
    const LawyerWorkScreen(cases: false),
    account: verifiedLawyer,
    overrides: () => [
      lawyerWorkRepositoryProvider.overrideWithValue(
        _Work(_requests, [_soon, ..._cases]),
      ),
      lawyerProfileRepositoryProvider.overrideWithValue(_LawyerProfile()),
      _notices(NoticeKind.values),
    ],
  ),
  DesignFrame(
    'S04 Lawyer Cases',
    const LawyerWorkScreen(cases: true),
    account: verifiedLawyer,
    overrides: () => [
      lawyerWorkRepositoryProvider.overrideWithValue(_Work(_cases)),
      caseProgressRepositoryProvider.overrideWithValue(_Progress()),
      ..._voice(),
    ],
  ),
  DesignFrame(
    'S05 Earnings',
    const EarningsScreen(),
    account: verifiedLawyer,
    overrides: () => [
      earningsRepositoryProvider.overrideWithValue(_Earnings()),
    ],
  ),
  DesignFrame(
    'S06 Lawyer Profile',
    const LawyerProfileScreen(),
    account: verifiedLawyer,
    overrides: () => [
      lawyerProfileRepositoryProvider.overrideWithValue(_LawyerProfile()),
    ],
  ),
  DesignFrame(
    'S07 Ask Rights',
    const AskRightsScreen(),
    overrides: () => _rights(online: true),
  ),
  DesignFrame(
    'S08 Emergency Guide',
    const EmergencyGuideScreen(),
    overrides: _guide,
  ),
  DesignFrame(
    'S09 Nearby Lawyers',
    const NearbyLawyersScreen(),
    overrides: _search,
    open: _nearMe,
  ),
  DesignFrame(
    'S10 History and Case',
    const CitizenHistoryScreen(),
    overrides: _history,
  ),
  DesignFrame(
    'S11 Admin Overview',
    const AdminOverviewScreen(),
    account: administrator,
    overrides: () => _adminFrame(_figures),
  ),
  DesignFrame(
    'S11 Admin Overview without figures',
    const AdminOverviewScreen(),
    account: administrator,
    overrides: () => _adminFrame(null),
  ),
  DesignFrame(
    'S12 License Review',
    const AdminApplicationScreen(id: 'a0'),
    account: administrator,
    overrides: () => _adminFrame(null),
  ),
  DesignFrame(
    'Admin Lawyers',
    const AdminReviewScreen(),
    account: administrator,
    overrides: () => _adminFrame(null),
  ),
  DesignFrame(
    'Admin Content',
    const AdminContentScreen(),
    account: administrator,
    overrides: () => _adminFrame(null),
  ),
  DesignFrame(
    'S13 Reports and Content',
    const AdminReportsScreen(),
    account: administrator,
    overrides: () => _adminFrame(null),
  ),
  DesignFrame(
    'S14 Discover Lawyers',
    const LawyerDirectoryScreen(),
    overrides: _search,
    open: _nearMe,
  ),
  DesignFrame(
    'S15 Filter Lawyers',
    const LawyerFiltersScreen(),
    overrides: _search,
    open: (tester) async {
      await _press('5 to 10 years', '5 سے 10')(tester);
      await _press('10 km', '10 کلومیٹر')(tester);
      await settle(tester);
      await _press('Criminal', 'فوجداری')(tester);
      await settle(tester);
    },
  ),
  DesignFrame(
    'S16 Profile and Settings',
    const CitizenProfileScreen(),
    overrides: _citizenProfile,
  ),
  DesignFrame(
    'S17 Lawyer Portfolio',
    const LawyerPortfolioScreen(lawyerId: 'l1'),
    overrides: _search,
    open: _nearMe,
  ),
  DesignFrame(
    'S18 Send Request',
    const ConsultationRequestScreen(lawyerId: 'l1', lawyerName: _lawyerName),
    overrides: () => [
      ..._directory(_Directory(_lawyers)),
      consultationRepositoryProvider.overrideWithValue(_Consultation()),
      rightsContentRepositoryProvider.overrideWithValue(_Rights()),
    ],
  ),
  DesignFrame(
    'S19 New Case',
    const NewCaseScreen(requestId: 'r1', now: longestDate),
    account: verifiedLawyer,
    overrides: _accepted,
  ),
  DesignFrame(
    'S20 Report Lawyer',
    const ReportLawyerScreen(lawyerId: 'l1'),
    overrides: () => [
      ..._directory(_Directory(_lawyers)),
      reportAttemptStoreProvider.overrideWithValue(_NoReportAttempt()),
    ],
  ),
  DesignFrame(
    'S21 Empty State',
    const LawyerWorkScreen(cases: false),
    account: verifiedLawyer,
    overrides: () => [
      lawyerWorkRepositoryProvider.overrideWithValue(_Work(const [])),
      lawyerProfileRepositoryProvider.overrideWithValue(_LawyerProfile()),
    ],
  ),
  DesignFrame(
    'S22 Offline Mode',
    const AskRightsScreen(),
    overrides: () => _rights(online: false),
  ),
  DesignFrame(
    'S23 Loading',
    const LawyerDirectoryScreen(),
    overrides: () => _directory(_Directory(null)),
  ),
  DesignFrame(
    'S24 Location Off',
    const NearbyLawyersScreen(),
    overrides: () => _search(problem: LocationProblem.off),
    open: _nearMe,
  ),
  const DesignFrame(
    'S25 Request Sent',
    RequestSentScreen(lawyerName: _lawyerName, purpose: 'legal_issue'),
  ),
];

/// What the app shows besides the frames: what opens over them, and screens of
/// its own. The design has no picture of these.
/// The views from the first quarter, [part] 1, to the last one, 4.
Iterable<DesignFrame> quarterOfViews(int part) => [
  for (final (index, view) in otherViews.indexed)
    if (index % 4 == part - 1) view,
];

final otherViews = <DesignFrame>[
  DesignFrame(
    'S03 accepted request',
    const LawyerWorkScreen(cases: false),
    account: verifiedLawyer,
    overrides: () => [
      lawyerWorkRepositoryProvider.overrideWithValue(
        _Work(const [
          LawyerWorkItem(id: 'r3', title: 'emergency', status: 'accepted'),
        ]),
      ),
      lawyerProfileRepositoryProvider.overrideWithValue(_LawyerProfile()),
      _phoneSharing(),
    ],
    open: _press(r'Accepted \(', r'قبول \('),
  ),
  DesignFrame(
    'S03 closed requests',
    const LawyerWorkScreen(cases: false),
    account: verifiedLawyer,
    overrides: () => [
      lawyerWorkRepositoryProvider.overrideWithValue(
        _Work([
          LawyerWorkItem(
            id: 'r4',
            title: 'emergency',
            status: 'declined',
            body: _situation,
            createdAt: _now,
          ),
          LawyerWorkItem(
            id: 'r5',
            title: 'legal_issue',
            status: 'cancelled',
            createdAt: _now,
          ),
        ]),
      ),
      lawyerProfileRepositoryProvider.overrideWithValue(_LawyerProfile()),
    ],
    open: _press(r'Declined \(', r'مسترد \('),
  ),
  DesignFrame(
    'S03 person who is gone',
    const LawyerWorkScreen(cases: false),
    account: verifiedLawyer,
    overrides: () => [
      lawyerWorkRepositoryProvider.overrideWithValue(
        _Work(const [
          LawyerWorkItem(
            id: 'r3',
            title: 'emergency',
            status: 'accepted',
            contact: ContactState.goneCanEnd,
          ),
        ]),
      ),
      lawyerProfileRepositoryProvider.overrideWithValue(_LawyerProfile()),
    ],
    open: _press(r'Accepted \(', r'قبول \('),
  ),
  DesignFrame(
    'S04 person who is gone',
    const LawyerWorkScreen(cases: true),
    account: verifiedLawyer,
    overrides: () => [
      lawyerWorkRepositoryProvider.overrideWithValue(
        _Work(const [
          LawyerWorkItem(
            id: 'c1',
            title: 'State vs Synthetic Khan, bail hearing',
            status: 'hearing',
            clientName: 'Synthetic Afridi',
            court: 'District Court Peshawar',
            sharing: CaseSharing.shared,
            feeStatus: FeeStatus.free,
            contact: ContactState.gone,
          ),
        ]),
      ),
      lawyerProfileRepositoryProvider.overrideWithValue(_LawyerProfile()),
    ],
  ),
  DesignFrame(
    'S10 lawyer who is gone',
    const CitizenHistoryScreen(),
    overrides: () => _history(lawyer: ContactState.goneCanEnd),
  ),
  DesignFrame(
    'S10 no phone number shared, new notices',
    const CitizenHistoryScreen(),
    overrides: () => _history(
      phone: FakePhoneSharing(hasPhone: false),
      notices: NoticeKind.values,
    ),
  ),
  DesignFrame(
    'S10 phone sharing not loaded',
    const CitizenHistoryScreen(),
    overrides: () => _history(
      phone: FakePhoneSharing()
        ..onLoad = () async => throw StateError('offline'),
    ),
  ),
  DesignFrame(
    'S10 requests without an answer',
    const CitizenHistoryScreen(),
    overrides: () => _history(onlyOpen: true),
  ),
  _over('S16', 'change the name', [_pressIcon(HaqIcons.pencil)]),
  _over('S16', 'delete the history', [
    _press('Delete my history', 'میرا تاریخچہ حذف کریں'),
  ], dialog: true),
  for (final (who, account) in [
    ('citizen', eligibleCitizen),
    ('lawyer', verifiedLawyer),
    ('administrator', administrator),
  ])
    _settings(who, account),
  _over('S10', 'rating', [
    _menuOf(1),
    _press('Rate this lawyer', 'اس وکیل کو ریٹنگ دیں'),
    _pressIcon(HaqIcons.starLine),
  ], dialog: true),
  _over('S10', 'all updates', [
    _menuOf(0),
    _press('All updates', 'تمام اپڈیٹس'),
  ]),
  _over('S10', 'share the phone number', [
    _menuOf(1),
    _press('Share my phone number', 'میرا فون نمبر شیئر کریں'),
  ], dialog: true),
  _over('S04', 'stage move, not confirmed', [
    _press('Move to', 'کے مرحلے میں لے جائیں'),
    _pressLast(FilledButton),
  ]),
  _over('S04', 'quick update, not confirmed', [
    _type('Bring a copy of the FIR'),
    _press('Post Update', 'اپڈیٹ شامل کریں'),
  ]),
  _over('S04', 'update that stays private', [
    _press('Notify client', 'موکل کو خود بخود'),
  ]),
  _over('S04', 'voice note', [
    _menuOf(1),
    _press('Add a voice note', 'صوتی پیغام شامل کریں'),
  ]),
  _over('S04', 'stop sharing', [
    _menuOf(0),
    _press('Stop sharing', 'شیئرنگ روکیں'),
  ], dialog: true),
  _over('S10', 'end request', [
    _menuOf(1),
    _press('End request', 'درخواست ختم کریں'),
  ], dialog: true),
  const DesignFrame(
    'S19 without a request',
    NewCaseScreen(now: longestDate),
    account: verifiedLawyer,
  ),
  DesignFrame(
    'S19 with a voice note',
    const NewCaseScreen(requestId: 'r1', now: longestDate),
    account: verifiedLawyer,
    overrides: _accepted,
    open: (tester) async {
      for (final icon in [HaqIcons.mic, HaqIcons.stop]) {
        await _pressIcon(icon)(tester);
        await settle(tester);
      }
    },
  ),
  DesignFrame(
    'S19 share',
    NewCaseScreen(requestId: 'r1', now: longestDate),
    account: verifiedLawyer,
    open: _fillAndShare,
  ),
  _over('S04', 'saved updates', [
    _menuOf(0),
    _press('View updates', 'اپڈیٹس دیکھیں'),
  ]),
  _over('S04', 'mark paid, not confirmed', [
    _press('Mark Paid', 'ادائیگی درج کریں'),
    _pressLast(FilledButton),
  ]),
  _over('S06', 'edit form', [_press('Edit Profile', 'پروفائل میں ترمیم')]),
  _over('S06', 'stop sharing the office pin', [
    _press('Edit Profile', 'پروفائل میں ترمیم'),
    _press('Stop sharing office pin', 'دفتر کا مقام شیئر کرنا بند کریں'),
  ]),
  _over('S07', 'a book from the shelf', [_takeBook]),
  _over('S07', 'article', [_takeBook, _press('Full article', 'مکمل آرٹیکل')]),
  _over('S07', 'exact text', [
    _takeBook,
    _press('Full article', 'مکمل آرٹیکل'),
    _press('Exact text', 'اصل متن'),
  ]),
  _over('S07', 'no voice to listen with', [
    _takeBook,
    _press('Listen', 'سنیں'),
  ]),
  _over('S07', 'no speech recognition', [_pressIcon(HaqIcons.mic)]),
  _over('S07', 'several answers', [
    _type('arrest and privacy'),
    _press('Find my rights', 'میرے حقوق دکھائیں'),
  ]),
  _over('S07', 'no answer', [
    _type('zzzz'),
    _press('Find my rights', 'میرے حقوق دکھائیں'),
  ]),
  DesignFrame(
    'S08 no contact saved',
    const EmergencyGuideScreen(),
    overrides: () => _guide(contact: false),
  ),
  DesignFrame(
    'S08 no location',
    const EmergencyGuideScreen(),
    overrides: () => _guide(problem: LocationProblem.off),
    open: (tester) async {
      await tester.tap(find.textContaining(RegExp('GPS Pin|تیار SMS')).first);
      await settle(tester);
    },
  ),
  _over('S12', 'approve', [
    _tick(0),
    _tick(1),
    _press('Approve &', 'منظور کریں اور'),
  ], dialog: true),
  _over('S12', 'approve without the checks', [
    _press('Approve &', 'منظور کریں اور'),
  ]),
  _over('S12', 'reject without a reason', [
    _press('Reject with Reason', 'وجہ کے ساتھ مسترد'),
  ]),
  _over('S12', 'bar card', [_press('^View', '^دیکھیں')], dialog: true),
  _over('Admin Lawyers', 'suspend a verified lawyer', [
    _press(r'^Suspend$', r'^معطل کریں$'),
  ], dialog: true),
  _over('Admin Lawyers', 'reinstate', [
    _press('Reinstate', 'بحال کریں'),
  ], dialog: true),
  _over('Admin Content', 'helpline', [
    _press('Police emergency', 'پولیس'),
  ], dialog: true),
  _over('Admin Content', 'new helpline, not filled in', [
    _press('Add a helpline', 'ہیلپ لائن شامل'),
    _pressLast(FilledButton),
  ], dialog: true),
  _over('Admin Content', 'review', [
    _press('about arrest'),
    _pressLast(FilledButton),
  ], dialog: true),
  _over('S13', 'dismiss', [_press('^Dismiss', '^خارج کریں')]),
  _over('S13', 'closed report', [_press('Adv. Synthetic Yousafzai')]),
  _over('S13', 'suspend', [
    _press('Suspend Lawyer', 'وکیل معطل کریں'),
    _type('Synthetic reason for a layout check'),
    _pressLast(FilledButton),
  ], dialog: true),
  _over('S18', 'rights that match', [
    _type('Police arrested my brother without a warrant'),
    _press('Art. 10', 'آرٹیکل'),
  ]),
  _over('S19', 'date', [_pickDate], fromMaterial: true),
  _over('S19', 'year', [
    _pickDate,
    _pressIcon(Icons.arrow_drop_down),
  ], fromMaterial: true),
  _over('S19', 'typed date, not valid', [
    _pickDate,
    _pressIcon(Icons.edit_outlined),
    _type('99'),
    _pressLast(TextButton),
  ], fromMaterial: true),
  _over('S19', 'time', [_pickTime], fromMaterial: true),
  _over('S19', 'typed time, not valid', [
    _pickTime,
    _pressIcon(Icons.keyboard_outlined),
    _type('99'),
    _pressLast(TextButton),
  ], fromMaterial: true),
  _over('S19', 'discard', [
    _type('99'),
    (tester) async => tester.binding.handlePopRoute(),
  ], dialog: true),
  _over('S20', 'send', [_pressLast(HaqCheckRow), _pressLast(FilledButton)]),
  for (final (what, answers) in const [
    ('sent before', true),
    ('sent before, not checked', false),
  ])
    DesignFrame(
      'S20 $what',
      const ReportLawyerScreen(lawyerId: 'l1'),
      overrides: () => [
        ..._directory(_Directory(_lawyers)),
        reportAttemptStoreProvider.overrideWithValue(_SentReport(answers)),
        reportRepositoryProvider.overrideWithValue(_SentReport(answers)),
      ],
    ),
  DesignFrame(
    'S09 by city',
    const NearbyLawyersScreen(),
    overrides: _search,
    open: _press('Labour', 'مزدوری'),
  ),
  DesignFrame(
    'S09 cities',
    const NearbyLawyersScreen(),
    overrides: _search,
    open: (tester) async {
      await _press('City: ', 'شہر: ')(tester);
      await tester.pumpAndSettle();
    },
  ),
  DesignFrame(
    'S09 place not found',
    const NearbyLawyersScreen(),
    overrides: () => _search(problem: LocationProblem.notFound),
    open: _nearMe,
  ),
  DesignFrame(
    'S14 a name',
    const LawyerDirectoryScreen(),
    overrides: _search,
    open: _type('synthetic'),
  ),
  DesignFrame(
    'S14 a name that nobody has',
    const LawyerDirectoryScreen(),
    overrides: _search,
    open: _type('zzzz'),
  ),
  DesignFrame(
    'S14 no lawyers yet',
    const LawyerDirectoryScreen(),
    overrides: () => _directory(_Directory(const [])),
  ),
  DesignFrame(
    'S15 without a location',
    const LawyerFiltersScreen(),
    overrides: () => _search(problem: LocationProblem.denied),
    open: _press('10 km', '10 کلومیٹر'),
  ),
  DesignFrame(
    'S24 without a city',
    const LawyerDirectoryScreen(),
    overrides: () => [
      citizenProfileRepositoryProvider.overrideWithValue(
        FakeProfiles()..first = const CitizenProfile(displayName: 'Synthetic'),
      ),
      lawyerDirectoryRepositoryProvider.overrideWithValue(_Directory(_lawyers)),
    ],
  ),
  for (final (who, lawyer, account) in const [
    ('citizen', false, eligibleCitizen),
    ('lawyer', true, verifiedLawyer),
  ])
    DesignFrame(
      'Notices of a $who',
      NoticesScreen(lawyer: lawyer),
      account: account,
      overrides: () => [
        _notices([...NoticeKind.values, null]),
      ],
    ),
  DesignFrame(
    'Notices, none yet',
    const NoticesScreen(lawyer: false),
    overrides: () => [_notices(const [])],
  ),
  DesignFrame(
    'Notices, not loaded',
    const NoticesScreen(lawyer: false),
    overrides: () => [
      noticesRepositoryProvider.overrideWithValue(
        FakeNotices()..loadError = StateError('offline'),
      ),
    ],
  ),
  const DesignFrame('Start', AppStartScreen()),
  const DesignFrame('Account', AccountScreen()),
  const DesignFrame('Privacy policy', PrivacyPolicyScreen(), account: null),
  const DesignFrame('Terms', TermsScreen(), account: null),
  _application('Lawyer application form', const LawyerApplicationScreen()),
  _application(
    'Lawyer application, sent',
    const LawyerApplicationScreen(),
    _sentApplication(ApplicationStatus.pending),
  ),
  _application(
    'Lawyer application, again',
    const LawyerApplicationScreen(),
    _sentApplication(ApplicationStatus.rejected),
  ),
  _application(
    'Lawyer application, not loaded',
    const LawyerApplicationScreen(),
    _sentApplication(ApplicationStatus.pending),
    eligibleCitizen,
  ),
  _application(
    'Lawyer application status',
    const LawyerApplicationStatusScreen(),
    _sentApplication(ApplicationStatus.rejected),
  ),
  ..._moreViews,
];

typedef _Step = Future<void> Function(WidgetTester tester);

/// The screen of frame [number] after [steps] on it.
DesignFrame _over(
  String number,
  String what,
  List<_Step> steps, {
  bool fromMaterial = false,
  bool dialog = false,
}) {
  final frame = designFrames.firstWhere(
    (frame) => frame.name.startsWith(number),
  );
  return DesignFrame(
    '$number $what',
    frame.screen,
    account: frame.account,
    overrides: frame.overrides,
    fromMaterial: fromMaterial,
    open: (tester) async {
      await frame.open?.call(tester);
      await _doAll(tester, steps);
      // Without its dialog the frame would check the screen behind it again.
      if (dialog) expect(find.byType(AlertDialog), findsOneWidget);
    },
  );
}

/// Fills in New Case and stops at the question before it is shared.
Future<void> _fillAndShare(WidgetTester tester) async {
  for (final (index, text) in const [
    'State vs Synthetic Khan, bail hearing',
    'Synthetic Afridi',
    'District Court Peshawar',
  ].indexed) {
    await tester.enterText(find.byType(TextField).at(index), text);
  }
  Future<void> press(Finder target) async {
    await tester.ensureVisible(target);
    await tester.pump();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  await press(find.byType(HaqChoice).first);
  for (final pick in [_pickDate, _pickTime]) {
    await pick(tester);
    await tester.pumpAndSettle();
    await press(find.byType(TextButton).last);
  }
  await press(find.textContaining(RegExp(r'^(Free|مفت)$')));
  await press(find.textContaining(RegExp(r'^(Nobody|کسی کو نہیں)$')));
  await press(
    find.textContaining(RegExp('The client of this|اس درخواست کا موکل')).last,
  );
  await press(find.textContaining(RegExp('Save Case|مقدمہ محفوظ کریں')));
  expect(find.byType(AlertDialog), findsOneWidget);
}

_Step _tap(Finder Function() target) => (tester) async {
  await tester.ensureVisible(target());
  await tester.pump();
  await tester.tap(target());
};

/// Presses the first text that has [en] in it, or [ur] in the Urdu app.
_Step _press(String en, [String? ur]) =>
    _tap(() => find.textContaining(RegExp(ur == null ? en : '$en|$ur')).first);

/// Takes the first book from the shelf of page 07 and lets it open.
Future<void> _takeBook(WidgetTester tester) async {
  await _tap(() => find.byType(ShelfBook).first)(tester);
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
  await tester.pump(const Duration(seconds: 2));
}

/// Opens the three dots of card [index].
_Step _menuOf(int index) => (tester) async {
  final menus = find.byType(HaqMenu);
  // A list builds its cards only when they come near on a small screen.
  for (var i = 0; i < 20 && menus.evaluate().length <= index; i++) {
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -200));
    await tester.pump();
  }
  await _tap(() => menus.at(index))(tester);
};

_Step _pressIcon(IconData icon) => _tap(() => find.byIcon(icon).last);

/// Ticks box [index].
_Step _tick(int index) => _tap(() => find.byType(HaqCheckRow).at(index));

_Step _pressLast(Type button) => _tap(
  () => find.byWidgetPredicate((widget) => widget.runtimeType == button).last,
);

/// Types into the last field, which is the one in what opened last.
_Step _type(String text) =>
    (tester) => tester.enterText(find.byType(TextField).last, text);

/// Lets the search know where the phone is, as a tap on "Near Me" does.
Future<void> _nearMe(WidgetTester tester) async {
  await ProviderScope.containerOf(tester.element(find.byType(Scaffold).first))
      .read(lawyerSearchProvider.notifier)
      .nearMe();
  await settle(tester);
}

final _pickDate = _press('Choose a date', 'تاریخ چنیں');
final _pickTime = _press('Choose a time', 'وقت چنیں');

const _lawyerName = 'Adv. Synthetic Mahmood Khan';
const _situation =
    'Police detained my brother without showing a warrant. '
    'We need urgent advice about bail and where he is held.';
final _now = DateTime.now();

/// A verified lawyer and an administrator, both with current consent.
const verifiedLawyer = AccountStatus(
  role: AccountRole.lawyer,
  isActive: true,
  lawyerStatus: LawyerApplicationStatus.verified,
  requiredConsentVersion: 'privacy-safety-v1',
  hasCurrentConsent: true,
);
const administrator = AccountStatus(
  role: AccountRole.admin,
  isActive: true,
  lawyerStatus: null,
  requiredConsentVersion: 'privacy-safety-v1',
  hasCurrentConsent: true,
);

final class _SignedOut implements AuthenticationRepository {
  @override
  Stream<AuthenticationEvent> get changes => const Stream.empty();

  @override
  Future<AuthenticationIdentity?> restoreSession() async => null;

  @override
  Never noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

final _requests = [
  LawyerWorkItem(
    id: 'r1',
    title: 'emergency',
    status: 'sent',
    body: _situation,
    createdAt: _now,
    articles: const ['10', '14'],
    citizenName: 'Synthetic Afridi',
    citizenCity: 'Peshawar',
  ),
  LawyerWorkItem(
    id: 'r2',
    title: 'legal_issue',
    status: 'sent',
    body: 'My landlord has kept the deposit.',
    createdAt: _now.subtract(const Duration(days: 1)),
    citizenName: 'Synthetic Gul',
  ),
];

final _cases = [
  LawyerWorkItem(
    id: 'c1',
    title: 'State vs Synthetic Khan, bail hearing',
    status: 'hearing',
    clientName: 'Synthetic Afridi',
    court: 'District Court Peshawar',
    hearingAt: _now.add(const Duration(hours: 2)),
    sharing: CaseSharing.shared,
    voiceNote: const VoiceNote('l1/c1/a.m4a', 24),
    feePaisa: 500000,
    feeStatus: FeeStatus.unpaid,
  ),
  LawyerWorkItem(
    id: 'c2',
    title: '2 shops: shared property case',
    status: 'evidence',
    sharing: CaseSharing.shared,
    reminderMinutes: 1440,
    clientName: 'Synthetic Noor & Co.',
    court: 'High Court',
    hearingAt: _now.add(const Duration(days: 9)),
    feePaisa: 1200000,
    feeStatus: FeeStatus.paid,
  ),
  const LawyerWorkItem(
    id: 'c3',
    title: 'Finished rent case',
    status: 'closed',
    clientName: 'Synthetic Gul',
    court: 'Rent Controller, D.I.K.',
    feeStatus: FeeStatus.free,
  ),
];

/// Its hearing is near enough for the line on Requests.
final _soon = LawyerWorkItem(
  id: 'c4',
  title: 'Synthetic Estates vs Synthetic Traders and Sons, stay application',
  status: 'hearing',
  court: 'Additional District and Sessions Court, Peshawar',
  hearingAt: _now.add(const Duration(hours: 2, minutes: 30)),
  feeStatus: FeeStatus.free,
);

List<Override> _voice() => [
  phoneVoiceProvider.overrideWithValue(FakeVoice()),
  voiceNoteRepositoryProvider.overrideWithValue(FakeVoiceNotes()),
];

/// New Case for an accepted request.
List<Override> _accepted() => [
  ..._voice(),
  lawyerWorkRepositoryProvider.overrideWithValue(
    _Work(const [
      LawyerWorkItem(
        id: 'r1',
        title: 'emergency',
        status: 'accepted',
        body: _situation,
        citizenName: 'Synthetic Afridi',
      ),
    ]),
  ),
];

/// One notice of each of [kinds]. The first three are new.
Override _notices(List<NoticeKind?> kinds) =>
    noticesRepositoryProvider.overrideWithValue(
      FakeNotices([
        for (final (index, kind) in kinds.indexed)
          Notice(
            id: 'n$index',
            kind: kind,
            at: _now.subtract(Duration(hours: 7 * index)),
            isNew: index < 3,
          ),
      ]),
    );

class _Work implements LawyerWorkRepository {
  _Work(this.items, [this.cases]);
  final List<LawyerWorkItem> items;

  /// Shown on Cases when it differs from [items].
  final List<LawyerWorkItem>? cases;

  @override
  Future<List<LawyerWorkItem>> load(
    String owner, {
    required bool cases,
  }) async => cases ? this.cases ?? items : items;

  @override
  Never noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

/// Reads the saved updates and leaves every action unconfirmed.
class _Progress implements CaseProgressRepository {
  @override
  Future<List<SavedCaseUpdate>> savedUpdates(
    String lawyerId,
    String caseId,
  ) async => [
    SavedCaseUpdate(
      body: 'Adjourned. Bring a copy of the FIR.',
      postedAt: _now.subtract(const Duration(days: 2)),
    ),
    SavedCaseUpdate(
      body: 'گواہوں کی فہرست جمع کرا دی گئی۔',
      postedAt: _now.subtract(const Duration(days: 6)),
    ),
  ];

  @override
  Future<progress.CaseUpdate> prepareUpdate(
    String lawyerId,
    String caseId,
    String body, {
    bool visible = false,
  }) async => progress.CaseUpdate(
    caseId: caseId,
    body: body,
    earlier: const {},
    visible: visible,
  );

  @override
  Never noSuchMethod(Invocation invocation) =>
      throw const CaseActionFailure(CaseActionProblem.unconfirmed);
}

LawyerApplication _sentApplication(ApplicationStatus status) =>
    LawyerApplication(
      status: status,
      license: '2018-1123',
      barCouncil: 'Khyber Pakhtunkhwa Bar Council',
      education: 'LLB (Hons), Synthetic University, 2014',
      practiceAreaId: 1,
      barCardPath: 'synthetic/card.jpg',
      submittedAt: _now.subtract(const Duration(days: 3)),
      reviewedAt: status == ApplicationStatus.rejected ? _now : null,
      rejectionReason: status == ApplicationStatus.rejected
          ? 'Licence 2018-1123 is not on the roll of the council.'
          : null,
    );

/// A screen of the lawyer application. Without [application] none was sent;
/// an [account] that does not agree with it cannot load it.
DesignFrame _application(
  String name,
  Widget screen, [
  LawyerApplication? application,
  AccountStatus? account,
]) => DesignFrame(
  name,
  screen,
  account:
      account ??
      AccountStatus(
        role: AccountRole.citizen,
        isActive: true,
        lawyerStatus: switch (application?.status) {
          ApplicationStatus.pending => LawyerApplicationStatus.pending,
          ApplicationStatus.rejected => LawyerApplicationStatus.rejected,
          null => null,
        },
        requiredConsentVersion: 'privacy-safety-v1',
        hasCurrentConsent: true,
      ),
  overrides: () => [
    lawyerApplicationRepositoryProvider.overrideWithValue(
      _Applications(application),
    ),
  ],
);

class _Applications implements LawyerApplicationRepository {
  _Applications(this.application);
  final LawyerApplication? application;

  @override
  Future<LawyerApplication?> load(String userId) async => application;

  @override
  Future<Applicant> applicant(String userId) async => (
    name: _lawyerName,
    city: 'Peshawar',
    areas: const [
      LawyerPracticeArea(1, 'Criminal law', 'فوجداری قانون'),
      LawyerPracticeArea(2, 'Family law', 'خاندانی قانون'),
    ],
  );

  @override
  Never noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _LawyerProfile implements LawyerProfileRepository {
  @override
  Future<LawyerProfile> load(String owner) async => const LawyerProfile(
    displayName: _lawyerName,
    verifiedLicense: '2018-1123',
    // Typed once, so it stays Urdu in the English app.
    barCouncil: 'خیبر پختونخوا بار کونسل',
    available: true,
    acceptsProBono: true,
    experienceYears: 8,
    consultationFeePaisa: 250000,
    city: 'Peshawar',
    bio: 'Criminal defence and family law. Synthetic text for a layout check.',
    officeAddress: '4-B, Synthetic Plaza, University Road',
    officeHours: 'Mon to Sat: 10 am to 5 pm\nSunday: Closed',
    phone: '0300-0000000',
    emergencyPhone: '0300-0000001',
    officePinSharedAt: '2026-12-01T09:00:00Z',
    languages: ['en', 'ur'],
    courts: ['District Court Peshawar', 'Peshawar High Court'],
    practiceAreaIds: [1, 2],
    practiceAreas: [
      LawyerPracticeArea(1, 'Criminal law', 'فوجداری قانون'),
      LawyerPracticeArea(2, 'Family law', 'خاندانی قانون'),
    ],
    education: 'LLB, Synthetic University',
    caseHighlights:
        'Synthetic highlight for a layout check\nA second synthetic highlight',
    casesHandled: 16,
  );

  @override
  Never noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _Earnings implements EarningsRepository {
  @override
  Future<EarningsSummary> summary(
    String lawyerId,
    EarningsPeriod period,
  ) async => EarningsSummary(
    today: _now,
    entries: [
      FeeEntry(
        caseId: 'c1',
        court: 'Additional District and Sessions Court, Peshawar',
        caseType: 'criminal',
        day: _now,
        title: 'State vs Synthetic Khan, bail hearing',
        clientName: 'Synthetic Afridi',
        amountPaisa: 1200000,
        status: FeeStatus.unpaid,
      ),
      FeeEntry(
        caseId: 'c2',
        court: 'Rent Controller, D.I.K.',
        caseType: 'property',
        day: DateTime(_now.year, _now.month - 1, 5),
        title: '2 shops: shared property case',
        clientName: 'Synthetic Noor & Co.',
        amountPaisa: 500000,
        status: FeeStatus.unpaid,
      ),
      FeeEntry(
        caseId: 'c3',
        court: 'High Court',
        caseType: 'property',
        day: DateTime(_now.year, _now.month - 2, 5),
        title: 'Estate of Synthetic Gul',
        clientName: 'Synthetic Gul',
        amountPaisa: 4500000,
        status: FeeStatus.paid,
      ),
      const FeeEntry(
        caseId: 'c4',
        caseType: 'family',
        title: 'Free advice case',
        clientName: 'Synthetic Bibi',
        amountPaisa: 0,
        status: FeeStatus.free,
      ),
    ],
  );
}

List<Override> _rights({required bool online}) => [
  rightsContentRepositoryProvider.overrideWithValue(_Rights()),
  readAloudProvider.overrideWithValue(_NoVoice()),
  questionRepositoryProvider.overrideWithValue(FakeQuestions()),
  articleReviewRepositoryProvider.overrideWithValue(_Reviews()),
  speechInputProvider.overrideWithValue(FakeSpeech()..unavailable = true),
  onlineStatusProvider.overrideWith((ref) => Stream.value(online)),
];

/// The second article was reviewed, the first was not.
class _Reviews implements ArticleReviewRepository {
  @override
  Future<List<ArticleReview>?> onPhone() async => null;

  @override
  Future<List<ArticleReview>> load() async => [
    ArticleReview(
      articleNo: '14',
      reviewer: 'Synthetic Reviewer',
      reviewedOn: DateTime(2026, 9, 14),
      textHash: articleTextHash((await _Rights().articles()).last),
    ),
  ];
}

class _Helplines implements HelplineRepository {
  @override
  Future<List<Helpline>?> onPhone() async => null;

  @override
  Future<List<Helpline>> load() async => bundledHelplines;
}

/// The Emergency Guide of a citizen who saved a contact, or of one who did not.
List<Override> _guide({bool contact = true, LocationProblem? problem}) => [
  if (contact)
    ..._citizenProfile()
  else
    citizenProfileRepositoryProvider.overrideWithValue(
      FakeProfiles()..first = const CitizenProfile(),
    ),
  helplineRepositoryProvider.overrideWithValue(_Helplines()),
  phoneLocationProvider.overrideWithValue(FakeLocation()..problem = problem),
  externalAppProvider.overrideWithValue((_) async => true),
];

class _NoVoice implements ReadAloud {
  @override
  Future<ReadStart> read(
    String text, {
    required bool urdu,
    required void Function(bool failed) onEnd,
  }) async => ReadStart.noVoice;

  @override
  Future<void> stop() async {}
}

class _Rights implements RightsContentRepository {
  @override
  Future<List<RightsArticle>> articles() async => const [
    RightsArticle(
      no: '10',
      title: 'Synthetic title about arrest and detention',
      category: 'police',
      keywords: ['arrest', 'police'],
      simpleEn: 'Synthetic summary for a layout check. It is not legal text.',
      simpleUr: 'لے آؤٹ کی جانچ کے لیے مصنوعی خلاصہ۔ یہ قانونی متن نہیں۔',
      official:
          '(1) Synthetic exact text for a layout check, long enough to wrap '
          'over several lines on a narrow screen.\n(a) A synthetic paragraph.',
      pdfPage: 30,
    ),
    RightsArticle(
      no: '14',
      title: 'Synthetic title about privacy and dignity',
      category: 'police',
      keywords: ['privacy'],
      simpleEn: 'Another synthetic summary for a layout check.',
      simpleUr: 'لے آؤٹ کی جانچ کے لیے ایک اور مصنوعی خلاصہ۔',
    ),
  ];
}

List<Override> _citizenProfile() => [
  citizenProfileRepositoryProvider.overrideWithValue(
    FakeProfiles()
      ..first = const CitizenProfile(
        displayName: 'Synthetic Afridi',
        city: 'Peshawar',
        phone: '0300-0000000',
        emergencyPhone: '0300-0000001',
        linkedProvider: AuthenticationProvider.google,
      ),
  ),
];

List<Override> _directory(_Directory directory) => [
  ..._citizenProfile(),
  lawyerDirectoryRepositoryProvider.overrideWithValue(directory),
  lawyerPortfolioRepositoryProvider.overrideWithValue(directory),
];

/// The three pages of the search, with a location and with saved filters.
List<Override> _search({LocationProblem? problem}) => [
  ..._directory(_Directory(_lawyers)),
  phoneLocationProvider.overrideWithValue(FakeLocation()..problem = problem),
  savedFiltersStoreProvider.overrideWithValue(
    SavedFiltersStore(
      MemoryPreferences()
        ..values[SavedFiltersStore.key] = jsonEncode([
          const LawyerFilters(categoryId: 1, maximumKm: 10).toJson(),
          const LawyerFilters(categoryId: 3, freeOnly: true).toJson(),
        ]),
    ),
  ),
];

const _categories = [
  humanRights,
  criminal,
  cyber,
  family,
  labour,
  property,
  tax,
];

const _lawyers = [
  DirectoryLawyer(
    id: 'l1',
    name: _lawyerName,
    city: 'Peshawar',
    experienceYears: 8,
    feePaisa: 250000,
    proBono: true,
    categories: [criminal, family, humanRights],
    languages: ['ur', 'ps', 'en'],
    courts: ['District Court Peshawar', 'Peshawar High Court'],
    ratingAverage: 4.7,
    ratingCount: 23,
    casesHandled: 31,
    officePin: (latitude: 34.014, longitude: 71.567),
  ),
  DirectoryLawyer(
    id: 'l2',
    name: 'Adv. Synthetic Yousafzai',
    city: 'Peshawar',
    experienceYears: 1,
    feePaisa: 0,
    proBono: false,
    categories: [family],
    languages: ['ur'],
  ),
  DirectoryLawyer(
    id: 'l3',
    name: 'Adv. Synthetic Shah',
    city: 'Mardan',
    experienceYears: 12,
    feePaisa: 150000,
    proBono: false,
    categories: [property, tax],
    languages: ['ur', 'en'],
    courts: ['High Court'],
    ratingAverage: 4.2,
    ratingCount: 5,
  ),
  DirectoryLawyer(
    id: 'l4',
    name: 'Adv. Synthetic Gul',
    city: 'Islamabad',
    experienceYears: 20,
    feePaisa: 400000,
    proBono: false,
    available: false,
    categories: [labour],
    languages: ['ur', 'en'],
    courts: ['Supreme Court'],
  ),
];

class _Directory
    implements LawyerDirectoryRepository, LawyerPortfolioRepository {
  _Directory(this.lawyers);

  /// Null keeps the search loading.
  final List<DirectoryLawyer>? lawyers;

  @override
  Future<LawyerDirectory> load(String userId) => switch (lawyers) {
    final lawyers? => Future.value(
      LawyerDirectory(lawyers: lawyers, categories: _categories),
    ),
    null => Completer<LawyerDirectory>().future,
  };

  @override
  Future<LawyerPortfolio?> loadPortfolio(
    String userId,
    String lawyerId,
  ) async => LawyerPortfolio(
    summary: _lawyers.first,
    bio: 'Criminal defence and family law. Synthetic text for a layout check.',
    education: 'LLB, Synthetic University',
    caseHighlights: 'Synthetic highlight for a layout check.\nA second synthetic highlight.',
    officeAddress: '4-B, Synthetic Plaza, University Road',
    officeHours: '10 AM to 5 PM, Mon-Fri',
  );
}

class _Consultation implements ConsultationRepository {
  @override
  Future<String?> attempt(String owner, String lawyer) async => null;

  @override
  Never noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _NoReportAttempt extends ReportAttemptStore {
  @override
  Future<String?> read(String owner, String lawyer) async => null;
}

/// A report was sent before. The admin has not closed it, or that cannot be
/// checked.
class _SentReport extends ReportAttemptStore implements ReportRepository {
  _SentReport(this.answers);
  final bool answers;

  @override
  Future<String?> read(String owner, String lawyer) async => 'sent';

  @override
  Future<bool> hasOpen(String owner, String lawyer) async =>
      answers || (throw StateError('offline'));

  @override
  Never noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

Override _phoneSharing() => phoneSharingRepositoryProvider.overrideWithValue(
  FakePhoneSharing(otherPhone: '+00 000 000321', canEnd: true),
);

/// What the design shows on History: a case, the lawyer who accepted, and a
/// saved question. With [onlyOpen] two requests that wait or were declined.
List<Override> _history({
  ContactState lawyer = ContactState.active,
  FakePhoneSharing? phone,
  bool onlyOpen = false,
  List<NoticeKind> notices = const [],
}) => [
  ..._citizenProfile(),
  _notices(notices),
  questionRepositoryProvider.overrideWithValue(
    FakeQuestions()
      ..questions.add(
        AskedQuestion(
          id: 'q1',
          text: 'Police took my brother without papers',
          articles: const ['10'],
          askedAt: _now.subtract(const Duration(days: 11)),
          waits: onlyOpen,
        ),
      ),
  ),
  phoneSharingRepositoryProvider.overrideWithValue(
    phone ?? FakePhoneSharing(otherPhone: '0300 0000321', canEnd: true),
  ),
  citizenHistoryRepositoryProvider.overrideWithValue(
    onlyOpen ? _openRequests() : _sharedCase(lawyer),
  ),
  onlineStatusProvider.overrideWith((ref) => Stream.value(true)),
];

FakeHistory _sharedCase([ContactState lawyer = ContactState.active]) =>
    FakeHistory(
      [
        SentRequest(
          'Police detained my brother without a warrant.',
          'accepted',
          id: 'r1',
          lawyerId: 'l1',
          lawyerName: _lawyerName,
          wasAccepted: true,
          purpose: 'legal_issue',
          sentAt: _now.subtract(const Duration(days: 20)),
          contact: lawyer,
        ),
      ],
      [
        SharedCase(
          id: 'k1',
          title: 'State vs Khan · Bail',
          court: 'District Court',
          stage: 'hearing',
          progressPercent: 20,
          lawyerName: _lawyerName,
          hearingAt: DateTime(_now.year, _now.month, _now.day + 5, 10),
          updates: [
            CaseUpdate(
              'Bail petition filed for 2:00 PM.',
              postedAt: _now.subtract(const Duration(days: 2)),
            ),
          ],
          voiceNote: const VoiceNote('l1/k1/a.m4a', 24),
          contact: lawyer,
        ),
      ],
    );

FakeHistory _openRequests() => FakeHistory([
  SentRequest(
    'Advice about a rent deposit.',
    'sent',
    id: 'r2',
    lawyerId: 'l2',
    lawyerName: _lawyerName,
    purpose: 'consultation',
    sentAt: _now.subtract(const Duration(days: 4)),
  ),
  SentRequest(
    _situation,
    'declined',
    id: 'r3',
    lawyerId: 'l3',
    purpose: 'emergency',
    sentAt: _now.subtract(const Duration(days: 9)),
  ),
]);

const _figures = AdminOverviewCounts(
  questionsAsked: 318,
  questionsThisWeek: 47,
  openReports: 1,
  verifiedLawyers: 18,
  lawyersByCity: [
    (city: 'Peshawar', lawyers: 9),
    (city: 'Islamabad', lawyers: 5),
    (city: null, lawyers: 4),
  ],
  requestsByStatus: {
    RequestStatus.sent: 24,
    RequestStatus.accepted: 61,
    RequestStatus.declined: 9,
    RequestStatus.cancelled: 2,
  },
);

/// The data of an admin page, with what the app shows to everybody.
List<Override> _adminFrame(AdminOverviewCounts? figures) => [
  ..._adminData(figures),
  rightsContentRepositoryProvider.overrideWithValue(_Rights()),
  articleReviewRepositoryProvider.overrideWithValue(_Reviews()),
  helplineRepositoryProvider.overrideWithValue(_Helplines()),
];

List<Override> _adminData(AdminOverviewCounts? figures) {
  final data = _Admin(figures);
  return [
    adminOverviewRepositoryProvider.overrideWithValue(data),
    adminReviewRepositoryProvider.overrideWithValue(data),
    suspendedLawyersRepositoryProvider.overrideWithValue(_Suspended()),
    formerSuspensionsRepositoryProvider.overrideWithValue(
      NobodySuspendedBefore(),
    ),
    verifiedLawyersRepositoryProvider.overrideWithValue(_Verified()),
    adminActivityRepositoryProvider.overrideWithValue(data),
    reportModerationRepositoryProvider.overrideWithValue(data),
    citizenModerationRepositoryProvider.overrideWithValue(_NoCitizens()),
  ];
}

class _NoCitizens implements CitizenModerationRepository {
  @override
  Future<List<CitizenReport>> reports(String admin) async => const [];

  @override
  Future<List<SuspendedCitizen>> suspended(String admin) async => const [];

  @override
  Never noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _Verified implements VerifiedLawyersRepository {
  @override
  Future<List<VerifiedLawyer>> verified(String adminId) async => const [
    VerifiedLawyer(
      id: 'l8',
      name: 'Adv. Synthetic Muhammad Abdullah Khan Yousafzai',
      license: '2014-0789',
      city: 'Rawalpindi',
    ),
  ];

  @override
  Never noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _Suspended implements SuspendedLawyersRepository {
  @override
  Future<List<SuspendedLawyer>> suspended(String adminId) async => const [
    SuspendedLawyer(
      id: 'l9',
      name: 'Adv. Synthetic Yousafzai',
      license: '2011-0456',
      reason: 'Took a fee and did not appear at 2 hearings.',
    ),
  ];

  @override
  Never noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _Admin
    implements
        AdminOverviewRepository,
        AdminReviewRepository,
        AdminActivityRepository,
        ReportModerationRepository {
  _Admin(this.figures);
  final AdminOverviewCounts? figures;

  @override
  Future<List<PastDecision>> decisions(String userId, {int most = 5}) async => [
    (name: _lawyerName, approved: true, reason: null, at: _now),
    (
      name: 'Adv. Synthetic Yousafzai',
      approved: false,
      reason: 'the licence is not on the roll of the council',
      at: _now,
    ),
  ];

  @override
  Future<AdminOverviewCounts> counts(String adminId) async =>
      figures ?? (throw StateError('no figures'));

  @override
  Future<LogSummary> summary(String adminId) async =>
      (approvalsToday: 3, rejectionsToday: 1, suspensionsThisWeek: 0);

  @override
  Future<List<ArticleSearches>> searchedArticles(String adminId) async =>
      const [(article: '10', searches: 41), (article: '14', searches: 12)];

  @override
  Future<List<PendingApplication>> pending(String userId) async => [
    PendingApplication(
      id: 'a0',
      name: 'Adv. Synthetic Gul Rehman',
      license: '2015-0789',
      council: 'Islamabad Bar Council',
      city: 'Islamabad',
      education: 'LLB, Synthetic Law College, 2012',
      areasEn: const ['Criminal', 'Family'],
      areasUr: const ['فوجداری', 'خاندانی'],
      barCardPath: 'a0/photo.jpg',
      submittedAt: _now.subtract(const Duration(days: 4)),
    ),
    PendingApplication(
      id: 'a1',
      license: '2018-1123',
      council: 'Khyber Pakhtunkhwa Bar Council',
      city: 'Peshawar',
      submittedAt: _now.subtract(const Duration(days: 3)),
    ),
  ];

  @override
  Future<List<AuditEvent>> recent(String adminId) async => [
    AuditEvent(
      id: 'e1',
      action: 'report_dismissed',
      targetType: 'report',
      occurredAt: _now.subtract(const Duration(hours: 2)),
      reason: 'Synthetic reason for a layout check',
    ),
    AuditEvent(
      id: 'e2',
      action: 'lawyer_application_approve',
      targetType: 'lawyer',
      occurredAt: _now.subtract(const Duration(days: 1)),
    ),
  ];

  @override
  Future<List<ModerationReport>> reports(String adminId) async => [
    ModerationReport(
      id: 'p1',
      lawyerName: _lawyerName,
      reason: 'Fee dispute',
      details: 'Asked for extra payment outside the agreed consultation fee.',
      reporters: 3,
      status: ReportStatus.open,
      reportedAt: _now.subtract(const Duration(days: 1)),
    ),
    ModerationReport(
      id: 'p2',
      lawyerName: 'Adv. Synthetic Yousafzai',
      reason: 'Rude behaviour',
      status: ReportStatus.dismissed,
      reportedAt: _now.subtract(const Duration(days: 4)),
    ),
  ];

  @override
  Never noSuchMethod(Invocation invocation) => throw UnimplementedError();
}
