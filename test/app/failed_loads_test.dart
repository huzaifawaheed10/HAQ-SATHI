import 'dart:io';

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/admin/data/supabase_verified_lawyers_repository.dart';
import 'package:haqsathi/app/router/route_access.dart';
import 'package:haqsathi/features/account/domain/account_status.dart';
import 'package:haqsathi/features/admin/data/report_moderation_repository.dart';
import 'package:haqsathi/features/admin/data/supabase_admin_activity_repository.dart';
import 'package:haqsathi/features/admin/data/supabase_admin_overview_repository.dart';
import 'package:haqsathi/features/admin/data/supabase_admin_review_repository.dart';
import 'package:haqsathi/features/discovery/data/supabase_lawyer_directory_repository.dart';
import 'package:haqsathi/features/earnings/data/earnings_repository.dart';
import 'package:haqsathi/features/lawyer_application/data/supabase_lawyer_application_repository.dart';
import 'package:haqsathi/features/lawyer_profile/data/lawyer_work_repository.dart';
import 'package:haqsathi/features/lawyer_profile/data/supabase_lawyer_profile_repository.dart';
import 'package:haqsathi/features/notices/data/supabase_notices_repository.dart';
import 'package:haqsathi/features/profile/data/citizen_history_repository.dart';
import 'package:haqsathi/features/profile/data/supabase_citizen_profile_repository.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

import '../support/app_harness.dart';
import '../support/design_frames.dart';
import '../support/profile_fakes.dart';
import '../support/silent_server.dart';

typedef _Screen = (
  String name,
  AccountStatus account,
  String path,
  String message,
  (SilentServer, Override) Function() server,
);

(SilentServer, Override) _with<S extends SilentServer>(
  S server,
  Override Function(S server) override,
) => (server, override(server));

/// Every screen that loads something, and what it says when that fails.
final _screens = <_Screen>[
  (
    'Find a lawyer',
    eligibleCitizen,
    lawyerDirectoryPath,
    'Lawyers could not be loaded. Check your connection and try again.',
    () => _with(
      SilentDirectory(),
      lawyerDirectoryRepositoryProvider.overrideWithValue,
    ),
  ),
  (
    'Nearby lawyers',
    eligibleCitizen,
    nearbyLawyersPath,
    'Lawyers could not be loaded. Check your connection and try again.',
    () => _with(
      SilentDirectory(),
      lawyerDirectoryRepositoryProvider.overrideWithValue,
    ),
  ),
  (
    "a lawyer's page",
    eligibleCitizen,
    '$lawyerDirectoryPath/l1',
    'The lawyer profile could not be loaded. Try again.',
    () => _with(
      SilentPortfolios(),
      lawyerPortfolioRepositoryProvider.overrideWithValue,
    ),
  ),
  (
    'My Profile of a citizen',
    eligibleCitizen,
    citizenProfilePath,
    'We couldn’t load your profile. Please try again.',
    () => _with(
      SilentProfiles(),
      citizenProfileRepositoryProvider.overrideWithValue,
    ),
  ),
  (
    'History',
    eligibleCitizen,
    citizenHistoryPath,
    'Your requests and cases could not be loaded.',
    () => _with(
      SilentHistory(),
      citizenHistoryRepositoryProvider.overrideWithValue,
    ),
  ),
  (
    'the notices of a citizen',
    eligibleCitizen,
    citizenNoticesPath,
    'The notices could not be loaded. Check your connection and try again.',
    () => _with(SilentNotices(), noticesRepositoryProvider.overrideWithValue),
  ),
  (
    'the contact in the Emergency Guide',
    eligibleCitizen,
    citizenEmergencyPath,
    'Your emergency contact could not be loaded. Try again.',
    () => _with(
      SilentProfiles(),
      citizenProfileRepositoryProvider.overrideWithValue,
    ),
  ),
  (
    'the application of a lawyer',
    eligibleCitizen,
    lawyerApplicationPath,
    'could not',
    () => _with(
      SilentApplications(),
      lawyerApplicationRepositoryProvider.overrideWithValue,
    ),
  ),
  (
    'the state of that application',
    eligibleCitizen,
    lawyerApplicationStatusPath,
    'could not',
    () => _with(
      SilentApplications(),
      lawyerApplicationRepositoryProvider.overrideWithValue,
    ),
  ),
  (
    'the requests to a lawyer',
    verifiedLawyer,
    lawyerRequestsPath,
    'Unable to load. Please try again.',
    () => _with(SilentWork(), lawyerWorkRepositoryProvider.overrideWithValue),
  ),
  (
    'the cases of a lawyer',
    verifiedLawyer,
    lawyerCasesPath,
    'Unable to load. Please try again.',
    () => _with(SilentWork(), lawyerWorkRepositoryProvider.overrideWithValue),
  ),
  (
    'the profile of a lawyer',
    verifiedLawyer,
    lawyerProfilePath,
    'Could not load your profile.',
    () => _with(
      SilentLawyerProfiles(),
      lawyerProfileRepositoryProvider.overrideWithValue,
    ),
  ),
  (
    'the notices of a lawyer',
    verifiedLawyer,
    lawyerNoticesPath,
    'The notices could not be loaded. Check your connection and try again.',
    () => _with(SilentNotices(), noticesRepositoryProvider.overrideWithValue),
  ),
  (
    'Earnings',
    verifiedLawyer,
    lawyerEarningsPath,
    'could not',
    () => _with(SilentEarnings(), earningsRepositoryProvider.overrideWithValue),
  ),
  (
    'the admin figures',
    administrator,
    adminOverviewPath,
    'Some figures could not be loaded. Check your connection and try again.',
    () => _with(
      SilentFigures(),
      adminOverviewRepositoryProvider.overrideWithValue,
    ),
  ),
  (
    'the activity log',
    administrator,
    adminOverviewPath,
    'Activity could not be loaded. Try again.',
    () => _with(
      SilentActivity(),
      adminActivityRepositoryProvider.overrideWithValue,
    ),
  ),
  (
    'the applications to review',
    administrator,
    adminReviewPath,
    'Applications could not be loaded. Check your access and try again.',
    () =>
        _with(SilentReviews(), adminReviewRepositoryProvider.overrideWithValue),
  ),
  (
    'the verified lawyers',
    administrator,
    adminReviewPath,
    'Verified lawyers could not be loaded.',
    () => _with(
      SilentVerified(),
      verifiedLawyersRepositoryProvider.overrideWithValue,
    ),
  ),
  (
    'the reports',
    administrator,
    adminReportsPath,
    'could not',
    () => _with(
      SilentReports(),
      reportModerationRepositoryProvider.overrideWithValue,
    ),
  ),
];

const _errors = <String, Object>{
  'without internet': SocketException('Synthetic failure'),
  'after a server error': PostgrestException(
    message: 'Synthetic failure',
    code: '503',
  ),
};

void main() {
  for (final (name, account, path, message, fake) in _screens) {
    group('$name:', () {
      testWidgets('while the answer is on its way it shows progress', (
        tester,
      ) async {
        final (_, override) = fake();
        final app = await pumpApp(
          tester,
          account: account,
          overrides: [override],
        );
        await app.go(path);

        expect(app.path, path);
        // The lists of lawyers show empty cards in place of an indicator.
        final waiting = path == lawyerDirectoryPath || path == nearbyLawyersPath
            ? find.text('Finding verified lawyers near you…')
            : find.byWidgetPredicate((widget) => widget is ProgressIndicator);
        expect(waiting, findsWidgets);
        expect(find.text('Try again'), findsNothing);
      });

      for (final MapEntry(key: situation, value: error) in _errors.entries) {
        testWidgets('$situation it says so and can be tried again', (
          tester,
        ) async {
          final (server, override) = fake();
          server.error = error;
          final app = await pumpApp(
            tester,
            account: account,
            overrides: [override],
          );
          await app.go(path);

          expect(app.path, path);
          expect(
            find.textContaining(RegExp(message, caseSensitive: false)),
            findsWidgets,
          );
          expect(find.textContaining('Synthetic failure'), findsNothing);

          final reads = server.reads;
          await app.tapText('Try again');
          expect(server.reads, greaterThan(reads));
          expect(find.text('Try again'), findsWidgets);
        });
      }
    });
  }
}
