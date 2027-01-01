import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:haqsathi/core/platform/device_services.dart';
import 'package:haqsathi/core/platform/reminder_service.dart';
import 'package:haqsathi/core/settings/app_settings.dart';
import 'package:haqsathi/features/admin/domain/admin.dart';
import 'package:haqsathi/features/admin/presentation/admin_providers.dart';
import 'package:haqsathi/features/auth/domain/session.dart';
import 'package:haqsathi/features/auth/presentation/session_providers.dart';
import 'package:haqsathi/features/cases/domain/legal_case.dart';
import 'package:haqsathi/features/cases/presentation/case_providers.dart';
import 'package:haqsathi/features/discovery/domain/lawyer.dart';
import 'package:haqsathi/features/discovery/presentation/discovery_providers.dart';
import 'package:haqsathi/features/earnings/domain/earnings.dart';
import 'package:haqsathi/features/earnings/presentation/earnings_screen.dart';
import 'package:haqsathi/features/notifications/domain/app_notification.dart';
import 'package:haqsathi/features/notifications/presentation/notification_bell.dart';
import 'package:haqsathi/features/profile/domain/profile.dart';
import 'package:haqsathi/features/profile/presentation/profile_providers.dart';
import 'package:haqsathi/features/requests/domain/consultation.dart';
import 'package:haqsathi/features/requests/presentation/request_providers.dart';
import 'package:haqsathi/features/rights/domain/legal_content.dart';
import 'package:haqsathi/features/rights/domain/question_history.dart';
import 'package:haqsathi/features/rights/presentation/rights_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Invented sample data. No real person, license or case is used.
const family = PracticeArea(id: 1, nameEn: 'Family', nameUr: 'خاندانی');
const criminal = PracticeArea(id: 2, nameEn: 'Criminal', nameUr: 'فوجداری');

const lawyer = Lawyer(
  id: 'lawyer-1',
  name: 'Adv. Sample Lawyer',
  city: 'Peshawar',
  experienceYears: 8,
  feePaisa: 250000,
  available: true,
  takesFreeCases: false,
  areas: [family, criminal],
  languages: ['ur', 'ps'],
  courts: ['District Courts Peshawar', 'Peshawar High Court'],
  bio: 'Sample profile text about family and criminal work.',
  education: 'LLB, Sample University',
  officeAddress: 'Sample Plaza, Saddar',
  officeHours: 'Mon–Sat, 10am–5pm',
  caseHighlights: 'Recovery of maintenance\nBail in a bailable offence',
  latitude: 34,
  longitude: 71.54,
);

const otherLawyer = Lawyer(
  id: 'lawyer-2',
  name: 'Adv. Example Advocate',
  city: 'Lahore',
  experienceYears: 1,
  feePaisa: 0,
  available: true,
  takesFreeCases: true,
  areas: [criminal],
  languages: ['en'],
  courts: [],
);

const article10 = Article(
  number: '10',
  version: 1,
  titleEn: 'Safeguards as to arrest and detention',
  titleUr: 'گرفتاری اور نظر بندی سے تحفظ',
  officialText: 'Sample official text for tests.',
  summaryEn: 'Sample summary about arrest for tests.',
  summaryUr: 'گرفتاری کے بارے میں آزمائشی خلاصہ۔',
  keywordsEn: ['arrest', 'police', 'lawyer', '24 hours'],
  keywordsUr: ['گرفتار', 'پولیس'],
  sourcePage: 30,
  amendment: 'test edition',
  reviewer: 'Test Reviewer',
  reviewedAt: null,
);

const article25a = Article(
  number: '25A',
  version: 1,
  titleEn: 'Right to education',
  titleUr: 'تعلیم کا حق',
  officialText: 'Sample official text for tests.',
  summaryEn: 'Sample summary about school.',
  summaryUr: 'اسکول کے بارے میں آزمائشی خلاصہ۔',
  keywordsEn: ['school', 'education'],
  keywordsUr: ['اسکول', 'تعلیم'],
  sourcePage: 38,
  amendment: 'test edition',
  reviewer: 'Test Reviewer',
  reviewedAt: null,
);

const _sections = [
  GuideSection(title: 'Stay calm', items: ['First step', 'Second step']),
  GuideSection(title: 'What to ask', items: ['A question']),
];

const content = LegalContent(
  articles: [article10, article25a],
  guide: ArrestGuide(
    english: _sections,
    urdu: [
      GuideSection(title: 'پرسکون رہیں', items: ['پہلا قدم']),
    ],
    reviewer: 'Test Reviewer',
  ),
  helplines: [
    Helpline(
      id: 'h1',
      nameEn: 'Sample helpline',
      nameUr: 'نمونہ ہیلپ لائن',
      phone: '000',
      jurisdiction: 'Sample',
    ),
  ],
);

final _soon = DateTime.now().add(const Duration(days: 3));

Consultation consultation({
  ConsultationStatus status = ConsultationStatus.sent,
  bool iAmLawyer = false,
}) => Consultation(
  id: 'request-${status.name}',
  iAmLawyer: iAmLawyer,
  counterpartId: 'lawyer-1',
  counterpartName: iAmLawyer ? 'Sample Citizen' : lawyer.name,
  purpose: ConsultationPurpose.legalIssue,
  description: 'Sample problem text that a citizen would write here.',
  articleNumbers: const ['10'],
  status: status,
  myPhoneShared: true,
  counterpartPhoneShared: status == ConsultationStatus.accepted,
  createdAt: DateTime(2027, 1, 1, 9),
);

final legalCase = LegalCase(
  id: 'case-1',
  title: 'Sample v. Example',
  court: 'District Court, Peshawar',
  caseType: 'Family',
  stage: CaseStage.evidence,
  clientName: 'Sample Citizen',
  feePaisa: 5000000,
  payment: PaymentStatus.unpaid,
  createdAt: DateTime(2026, 12),
  hearingAt: _soon,
  reminderMinutes: 1440,
  privateNotes: 'PRIVATE NOTE',
  sharedWithName: 'Sample Citizen',
  sharedAt: DateTime(2026, 12, 2),
);

Session session({
  AccountRole role = AccountRole.citizen,
  LawyerStatus? lawyerStatus,
  bool active = true,
  bool consent = true,
}) => Session(
  user: const AuthUser(id: 'user-1', email: 'test@example.com'),
  status: AccountStatus(
    role: role,
    isActive: active,
    lawyerStatus: lawyerStatus,
    requiredConsentVersion: 'privacy-safety-v1',
    hasCurrentConsent: consent,
  ),
);

class FakeAuth implements AuthRepository {
  FakeAuth(this.current);

  Session? current;
  final _users = StreamController<AuthUser?>.broadcast();
  final recoveries = StreamController<void>.broadcast();
  final calls = <String>[];

  void setSession(Session? value) {
    current = value;
    _users.add(value?.user);
  }

  @override
  Stream<AuthUser?> get userChanges async* {
    yield current?.user;
    yield* _users.stream;
  }

  @override
  Stream<void> get passwordRecoveries => recoveries.stream;

  @override
  Future<SignInMethods> signInMethods() async => const SignInMethods(
    social: {SocialProvider.google, SocialProvider.facebook},
    email: true,
  );

  @override
  Future<AccountStatus> fetchStatus() async {
    if (current!.error case final error?) throw error;
    return current!.status!;
  }

  @override
  Future<void> acceptConsent(String version) async {
    calls.add('consent $version');
    current = session();
  }

  @override
  Future<void> deleteAccount() async {
    calls.add('delete');
    setSession(null);
  }

  @override
  Future<void> signOut() async {
    calls.add('signOut');
    setSession(null);
  }

  @override
  Future<void> signInWithEmail(String email, String password) async {
    calls.add('signIn $email');
    setSession(session());
  }

  @override
  Future<void> signUpWithEmail(
    String email,
    String password,
    String name,
  ) async => calls.add('signUp $email');
  @override
  Future<void> signInWithProvider(SocialProvider provider) async {}
  @override
  Future<void> sendPasswordReset(String email) async {}
  @override
  Future<void> setNewPassword(String password) async {}
}

class FakeContent implements LegalContentRepository {
  FakeContent(this.value);

  LegalContent value;

  @override
  Future<LegalContent> stored() async => value;
  @override
  Future<LegalContent> refresh() async => value;
}

class FakeQuestions implements QuestionHistoryRepository {
  final saved = <SavedQuestion>[
    SavedQuestion(
      id: 'q1',
      question: 'Police took my brother',
      articleNumbers: const ['10'],
      askedAt: DateTime(2027),
    ),
  ];
  bool failSave = false;

  @override
  Future<List<SavedQuestion>> list() async => [...saved];
  @override
  Future<void> save(String userId, String question, List<String> articles) {
    if (failSave) throw StateError('offline');
    saved.add(
      SavedQuestion(
        id: 'q${saved.length + 1}',
        question: question,
        articleNumbers: articles,
        askedAt: DateTime(2027),
      ),
    );
    return Future.value();
  }

  @override
  Future<void> delete(String id) async =>
      saved.removeWhere((question) => question.id == id);
  @override
  Future<void> deleteAll(String userId) async => saved.clear();
}

class FakeDirectory implements LawyerDirectory {
  final reports = <(String, String, String?)>[];

  @override
  Future<List<PracticeArea>> practiceAreas() async => const [family, criminal];
  @override
  Future<List<Lawyer>> listed() async => const [lawyer, otherLawyer];
  @override
  Future<void> report(
    String reporterId,
    String lawyerId,
    String reason,
    String? details,
  ) async => reports.add((lawyerId, reason, details));
}

class FakeConsultations implements ConsultationRepository {
  FakeConsultations({this.iAmLawyer = false});

  final bool iAmLawyer;
  final sent = <NewConsultation>[];
  final decisions = <(String, bool, bool)>[];
  final withdrawn = <String>[];
  Object? nextError;

  @override
  Future<List<Consultation>> mine() async => [
    for (final status in ConsultationStatus.values)
      consultation(status: status, iAmLawyer: iAmLawyer),
  ];
  @override
  Future<void> submit(NewConsultation request) async {
    sent.add(request);
    if (nextError case final error?) {
      nextError = null;
      throw error;
    }
  }

  @override
  Future<void> decide(
    String id, {
    required bool accept,
    required bool sharePhone,
  }) async => decisions.add((id, accept, sharePhone));
  @override
  Future<void> withdrawPhone(String id) async => withdrawn.add(id);
  @override
  Future<String?> counterpartPhone(String id) async => '0300-0000000';
}

class FakeCases implements CaseRepository {
  final calls = <String>[];

  @override
  Future<List<LegalCase>> mine() async => [legalCase];
  @override
  Future<List<SharedCase>> sharedWithMe() async => [
    SharedCase(
      id: 'case-1',
      lawyerName: lawyer.name,
      title: legalCase.title,
      court: legalCase.court,
      stage: legalCase.stage,
      sharedAt: DateTime(2026, 12, 2),
      hearingAt: _soon,
      latestUpdate: 'Documents were filed.',
    ),
  ];
  @override
  Future<List<CaseUpdate>> updates(String caseId) async => [
    CaseUpdate(
      body: 'Documents were filed.',
      visibleToClient: true,
      postedAt: DateTime(2026, 12, 20),
    ),
  ];
  @override
  Future<void> create(
    CaseDraft draft, {
    required bool free,
    required bool share,
    String? requestId,
  }) async => calls.add(
    'create ${draft.title} ${draft.feePaisa} free=$free share=$share '
    'request=$requestId',
  );
  @override
  Future<void> update(String caseId, CaseDraft draft) async =>
      calls.add('update $caseId');
  @override
  Future<void> advance(String caseId, CaseStage next) async =>
      calls.add('advance $caseId ${next.name}');
  @override
  Future<void> postUpdate(
    String caseId,
    String body, {
    required bool visible,
  }) async => calls.add('post $body $visible');
  @override
  Future<void> markPaid(String caseId) async => calls.add('paid $caseId');
  @override
  Future<void> withdrawSharing(String caseId) async =>
      calls.add('withdraw $caseId');
  @override
  Future<List<ActiveSharing>> activeSharing() async => [
    ActiveSharing(
      kind: SharingKind.phone,
      relatedId: 'request-accepted',
      name: lawyer.name,
      since: DateTime(2027),
    ),
  ];
}

class FakeEarnings implements EarningsRepository {
  @override
  Future<Earnings> fetch(EarningsPeriod period) async => Earnings(
    receivedPaisa: 12500000,
    outstandingPaisa: 5000000,
    totalPaisa: 17500000,
    averageFeePaisa: 4375000,
    totalCases: 5,
    completedCases: 2,
    pendingCases: 3,
    freeCases: 1,
    byType: const [CaseGroup(name: 'Family', cases: 3, feesPaisa: 9000000)],
    byCourt: const [CaseGroup(name: 'District Court, Peshawar', cases: 5)],
    byMonth: [
      for (var i = 0; i < 12; i++)
        MonthTotals(
          month: DateTime(2026, 2 + i),
          receivedPaisa: i * 500000,
          outstandingPaisa: (12 - i) * 200000,
        ),
    ],
  );
}

class FakeProfiles implements ProfileRepository {
  final calls = <String>[];
  Contacts _contacts = (phone: '0300-0000000', emergencyPhone: null);

  @override
  Future<BasicProfile> basic(String userId) async =>
      (name: 'Sample Citizen', city: 'Peshawar');
  @override
  Future<void> saveBasic(
    String userId, {
    required String name,
    String? city,
  }) async => calls.add('basic $name $city');
  @override
  Future<Contacts> contacts() async => _contacts;
  @override
  Future<void> saveContacts({String? phone, String? emergencyPhone}) async {
    calls.add('contacts $phone $emergencyPhone');
    _contacts = (phone: phone, emergencyPhone: emergencyPhone);
  }

  @override
  Future<LawyerApplication?> application() async => const LawyerApplication(
    submittedLicense: 'SAMPLE-1',
    barCouncil: 'Sample Bar Council',
    suspensionReason: 'Sample reason',
    rejectionReason: 'Sample reason',
  );
  @override
  Future<void> apply({
    required String license,
    required String barCouncil,
  }) async => calls.add('apply $license $barCouncil');
  @override
  Future<Lawyer?> lawyer(String userId) async => _lawyer;
  static const _lawyer = lawyerProfile;
  @override
  Future<void> saveLawyer(Lawyer current, LawyerProfileEdit edit) async =>
      calls.add('lawyer ${edit.feePaisa}');
  @override
  Future<void> setAvailability(
    String userId, {
    required bool available,
    required bool takesFreeCases,
  }) async => calls.add('availability $available $takesFreeCases');
  @override
  Future<void> setOfficePin(({double latitude, double longitude})? pin) async =>
      calls.add('pin $pin');
}

const lawyerProfile = lawyer;

class FakeNotifications implements NotificationRepository {
  @override
  Future<List<AppNotification>> latest() async => [
    for (final kind in NotificationKind.values)
      AppNotification(
        id: kind.name,
        kind: kind,
        createdAt: DateTime(2027),
        isRead: kind.index.isOdd,
        relatedId: 'case-1',
      ),
  ];
  @override
  Future<void> markAllRead(String userId) async {}
}

class FakeAdmin implements AdminRepository {
  final calls = <String>[];
  LawyerStatus applicationStatus = LawyerStatus.pending;

  ApplicationSummary get _summary => ApplicationSummary(
    userId: 'lawyer-1',
    name: lawyer.name,
    city: 'Peshawar',
    license: 'SAMPLE-1',
    barCouncil: 'Sample Bar Council',
    status: applicationStatus,
    submittedAt: DateTime(2027),
  );

  @override
  Future<AdminOverview> overview() async => const AdminOverview(
    lawyersByStatus: {'pending': 2, 'verified': 4},
    openReports: 1,
    requestsByStatus: {'sent': 3},
    savedQuestions: 20,
    questionsThisWeek: 5,
    lawyersByCity: {'Peshawar': 3, '': 1},
    topArticles: {'10': 9},
  );
  @override
  Future<List<ApplicationSummary>> applications(LawyerStatus status) async => [
    _summary,
  ];
  @override
  Future<ApplicationDetail> application(String userId) async =>
      ApplicationDetail(
        summary: _summary,
        experienceYears: 8,
        areas: const ['Family'],
        courts: const ['Sample Court'],
        languages: const ['ur'],
        bio: 'Sample',
        priorClosures: [
          (closedAt: DateTime(2026), wasSuspended: true, reports: 2),
        ],
      );
  @override
  Future<void> approve(String userId, String license) async =>
      calls.add('approve $license');
  @override
  Future<void> reject(String userId, String reason) async =>
      calls.add('reject $reason');
  @override
  Future<void> suspend(String userId, String reason) async =>
      calls.add('suspend $reason');
  @override
  Future<void> reinstate(
    String userId,
    String reason, {
    required bool list,
  }) async => calls.add('reinstate $reason $list');
  @override
  Future<List<LawyerReport>> reports(ReportStatus status) async => [
    LawyerReport(
      id: 'report-1',
      lawyerName: lawyer.name,
      reportCount: 2,
      reason: 'Fake or wrong information',
      status: ReportStatus.open,
      createdAt: DateTime(2027),
      details: 'Sample details',
    ),
  ];
  @override
  Future<void> resolveReport(
    String id,
    String reason, {
    required bool suspend,
  }) async => calls.add('resolve $reason $suspend');
  @override
  Future<List<AuditEvent>> audit() async => [
    (
      action: 'lawyer_suspended',
      targetType: 'lawyer',
      targetId: 'lawyer-1',
      occurredAt: DateTime(2027),
      reason: 'Sample reason',
    ),
  ];
  @override
  Future<List<ArticleVersion>> articles() async => const [
    ArticleVersion(article: article10, status: ContentStatus.draft),
    ArticleVersion(article: article25a, status: ContentStatus.published),
  ];
  @override
  Future<void> reviseArticle(
    Article base, {
    required String summaryEn,
    required String summaryUr,
    required List<String> keywordsEn,
    required List<String> keywordsUr,
  }) async => calls.add('revise ${base.number}');
  @override
  Future<void> publishArticle(
    Article article,
    String reviewer,
    DateTime day,
  ) async => calls.add('publish ${article.number} $reviewer');
  @override
  Future<void> withdrawArticle(String number, String reason) async =>
      calls.add('withdraw $number');
  @override
  Future<List<GuideVersion>> guides() async => const [
    GuideVersion(
      version: 1,
      status: ContentStatus.draft,
      english: _sections,
      urdu: _sections,
    ),
  ];
  @override
  Future<void> saveGuide(
    List<GuideSection> english,
    List<GuideSection> urdu,
  ) async => calls.add('saveGuide');
  @override
  Future<void> publishGuide(int version, String reviewer, DateTime day) async =>
      calls.add('publishGuide $reviewer');
  @override
  Future<List<HelplineRecord>> helplines() async => const [
    HelplineRecord(
      id: 'h1',
      nameEn: 'Sample helpline',
      nameUr: 'نمونہ',
      phone: '000',
      jurisdiction: 'Sample',
      sourceUrl: 'https://example.com',
      verified: false,
      active: false,
    ),
  ];
  @override
  Future<void> saveHelpline(HelplineRecord helpline) async =>
      calls.add('helpline ${helpline.active}');
}

class FakeApps implements ExternalApps {
  final opened = <String>[];

  @override
  Future<bool> call(String phone) async => _add('call $phone');
  @override
  Future<bool> composeSms(String phone, String body) async =>
      _add('sms $phone $body');
  @override
  Future<bool> whatsApp(String phone) async => _add('whatsapp $phone');
  @override
  Future<bool> directions({GeoPoint? pin, String? address}) async =>
      _add('directions $pin');
  @override
  Future<bool> web(String url) async => _add('web $url');
  @override
  Future<bool> email(String address) async => _add('email $address');

  bool _add(String call) {
    opened.add(call);
    return true;
  }
}

class FakeLocation implements LocationService {
  FakeLocation([this.result = LocationResult.granted]);

  final LocationResult result;
  int asked = 0;

  @override
  Future<(LocationResult, GeoPoint?)> current() async {
    asked++;
    return (
      result,
      result == LocationResult.granted
          ? (latitude: 34.01, longitude: 71.52)
          : null,
    );
  }

  @override
  Future<void> openSettings() async {}
}

class FakeReminders implements ReminderService {
  List<HearingReminder> scheduled = const [];
  int cancelled = 0;

  @override
  Future<bool> requestPermission() async => true;
  @override
  Future<void> replaceAll(Iterable<HearingReminder> reminders) async =>
      scheduled = reminders.toList();
  @override
  Future<void> cancelAll() async {
    cancelled++;
    scheduled = const [];
  }
}

/// One app's worth of fakes, wired through the real providers.
class TestWorld {
  TestWorld({
    Session? session,
    this.settings = const {},
    LegalContent legalContent = content,
    LocationResult location = LocationResult.granted,
  }) : auth = FakeAuth(session),
       contentRepository = FakeContent(legalContent),
       location = FakeLocation(location),
       consultations = FakeConsultations(
         iAmLawyer: session?.status?.role == AccountRole.lawyer,
       );

  final Map<String, Object> settings;
  final FakeAuth auth;
  final FakeContent contentRepository;
  final FakeLocation location;
  final FakeConsultations consultations;
  final questions = FakeQuestions();
  final directory = FakeDirectory();
  final cases = FakeCases();
  final profiles = FakeProfiles();
  final admin = FakeAdmin();
  final apps = FakeApps();
  final reminders = FakeReminders();

  Future<ProviderContainer> container() async {
    SharedPreferences.setMockInitialValues(settings);
    final store = await SharedPreferences.getInstance();
    return ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        sharedPreferencesProvider.overrideWithValue(store),
        authRepositoryProvider.overrideWithValue(auth),
        legalContentRepositoryProvider.overrideWithValue(contentRepository),
        questionHistoryRepositoryProvider.overrideWithValue(questions),
        lawyerDirectoryProvider.overrideWithValue(directory),
        consultationRepositoryProvider.overrideWithValue(consultations),
        caseRepositoryProvider.overrideWithValue(cases),
        earningsRepositoryProvider.overrideWithValue(FakeEarnings()),
        profileRepositoryProvider.overrideWithValue(profiles),
        notificationRepositoryProvider.overrideWithValue(FakeNotifications()),
        adminRepositoryProvider.overrideWithValue(admin),
        externalAppsProvider.overrideWithValue(apps),
        locationServiceProvider.overrideWithValue(location),
        reminderServiceProvider.overrideWithValue(reminders),
      ],
    );
  }
}
