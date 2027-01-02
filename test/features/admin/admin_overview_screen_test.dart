import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/router/route_access.dart';
import 'package:haqsathi/app/widgets/bell_button.dart';
import 'package:haqsathi/app/widgets/haq_parts.dart';
import 'package:haqsathi/features/admin/data/supabase_admin_overview_repository.dart';
import 'package:haqsathi/features/admin/data/supabase_admin_review_repository.dart';
import 'package:haqsathi/features/admin/domain/admin_overview.dart';
import 'package:haqsathi/features/admin/domain/admin_review.dart';
import 'package:haqsathi/features/admin/presentation/admin_overview_screen.dart';
import 'package:haqsathi/features/rights/data/bundled_rights_content_repository.dart';
import 'package:haqsathi/features/rights/domain/rights_article.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/design_frames.dart' show administrator;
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

  @override
  Never noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class FakeOverview implements AdminOverviewRepository {
  Object? error;

  AdminOverviewCounts figures = _figures;
  List<ArticleSearches> searched = const [];
  int loads = 0;

  @override
  Future<List<ArticleSearches>> searchedArticles(String adminId) async {
    if (error case final failure?) throw failure;
    return searched;
  }

  @override
  Future<AdminOverviewCounts> counts(String adminId) async {
    loads++;
    if (error case final failure?) throw failure;
    return figures;
  }
}

const _figures = AdminOverviewCounts(
  questionsAsked: 318,
  questionsThisWeek: 47,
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

class _Rights implements RightsContentRepository {
  @override
  Future<List<RightsArticle>> articles() async => const [
    RightsArticle(
      no: '10',
      title: 'Synthetic title',
      category: 'police',
      keywords: ['arrest'],
      simpleEn: 'Synthetic summary.',
      simpleUr: 'مصنوعی خلاصہ۔',
    ),
  ];
}

void main() {
  late FakeCitizenSession auth;
  late FakeLicenses licenses;
  late FakeOverview overview;

  setUp(() {
    auth = FakeCitizenSession();
    licenses = FakeLicenses();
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
      rightsContentRepositoryProvider.overrideWithValue(_Rights()),
      adminOverviewRepositoryProvider.overrideWithValue(overview),
    ],
  );

  /// The texts of the card with [label] as its heading, from top to bottom.
  List<String?> card(WidgetTester tester, String label) => [
    for (final text in tester.widgetList<Text>(
      find.descendant(
        of: find.ancestor(
          of: find.text(label),
          matching: find.byType(HaqSection),
        ),
        matching: find.byType(Text),
      ),
    ))
      text.data,
  ];

  /// The number of the tile with [label].
  String? tile(WidgetTester tester, String label) => tester
      .widget<HaqMetric>(
        find.byWidgetPredicate((w) => w is HaqMetric && w.label == label),
      )
      .value;

  for (final (waiting, reports, path) in [
    (2, 7, adminReviewPath),
    (0, 7, adminReportsPath),
  ]) {
    testWidgets('the bell counts $waiting applications and $reports reports', (
      tester,
    ) async {
      auth.status = administrator;
      licenses.items = [for (var i = 0; i < waiting; i++) _application('$i')];
      await start(tester);
      final bell = find.byType(BellButton);
      expect(
        find.descendant(of: bell, matching: find.text('${waiting + reports}')),
        findsOneWidget,
      );
      await tester.tap(bell);
      await settle(tester);
      expect(find.text('STUB $path'), findsOneWidget);
    });
  }

  testWidgets('the page has its tabs, and says who may see it', (tester) async {
    await start(tester);

    expect(find.text('Admin Console'), findsOneWidget);
    expect(find.text('Super Admin'), findsOneWidget);
    expect(find.text('Verification & Governance'), findsOneWidget);
    for (final (tab, path) in const [
      ('Lawyers', '/admin/lawyer-applications'),
      ('Reports', '/admin/reports'),
      ('Content', '/admin/content'),
    ]) {
      await tester.pumpWidget(const SizedBox());
      await start(tester);
      await tapText(tester, tab);
      await settle(tester);
      expect(find.text('STUB $path'), findsOneWidget, reason: tab);
    }
  });

  testWidgets('every figure is the one of the server', (tester) async {
    licenses.items = [_application('a'), _application('b')];
    await start(tester);

    expect(tile(tester, 'Verified lawyers'), '18');
    expect(find.text('2 lawyers to review'), findsOneWidget);
    expect(tile(tester, 'Open reports'), '7');
    expect(tile(tester, 'Questions asked'), '318');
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
    expect(find.text('Total'), findsOneWidget);
    expect(find.text('This week'), findsOneWidget);
    expect(find.text('47'), findsOneWidget);
  });

  const searched = 'Most searched articles (counts only)';

  testWidgets('the articles that were searched most have their titles', (
    tester,
  ) async {
    overview.searched = const [
      (article: '10', searches: 41),
      // One that this version of the app does not have.
      (article: '10A', searches: 5),
    ];
    await start(tester);

    expect(card(tester, searched), [
      searched,
      // The number on the book, the name and how often.
      ...['10', 'Article 10 (Synthetic title)', '41'],
      ...['10A', 'Art. 10A', '5'],
    ]);
  });

  testWidgets('no article may have been searched often enough', (tester) async {
    await start(tester);
    expect(
      find.text('No article was found five times in the last 30 days.'),
      findsOneWidget,
    );
  });

  testWidgets('without a verified lawyer the city card says 0', (tester) async {
    overview.figures = const AdminOverviewCounts(
      openReports: 0,
      verifiedLawyers: 0,
      lawyersByCity: [],
      requestsByStatus: {RequestStatus.sent: 0},
      questionsAsked: 0,
      questionsThisWeek: 0,
    );
    await start(tester);

    expect(card(tester, 'Verified lawyers by city'), [
      'Verified lawyers by city',
      '0',
    ]);
  });

  const failed =
      'Some figures could not be loaded. Check your connection and try again.';

  testWidgets('figures that failed to load can be loaded again', (
    tester,
  ) async {
    licenses.error = overview.error = StateError('network');
    await start(tester);
    expect(find.text(failed), findsOneWidget);
    expect(tile(tester, 'Open reports'), '–');
    expect(find.text('0'), findsNothing);

    licenses.error = overview.error = null;
    await tapText(tester, 'Try again');

    expect(find.text(failed), findsNothing);
    expect(tile(tester, 'Open reports'), '7');
    expect(find.text('No lawyer is waiting'), findsOneWidget);
  });

  testWidgets('a figure that loads is not shown as a number', (tester) async {
    licenses.hold = Completer<List<PendingApplication>>();
    await start(tester);
    expect(find.text('…'), findsOneWidget);
  });

  testWidgets('pulling down reads the figures again', (tester) async {
    await start(tester);
    expect(overview.loads, 1);

    await tester.fling(
      find.text('Verified lawyers'),
      const Offset(0, 600),
      1000,
    );
    await tester.pumpAndSettle();

    expect(overview.loads, 2);
  });

  testWidgets('the figures are labelled in Urdu', (tester) async {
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
}
