import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override, ProviderListenable;
import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/account/domain/account_status.dart';
import 'package:haqsathi/features/account/presentation/account_resolution_controller.dart';
import 'package:haqsathi/features/admin/data/report_moderation_repository.dart';
import 'package:haqsathi/features/admin/data/supabase_admin_activity_repository.dart';
import 'package:haqsathi/features/admin/data/supabase_admin_overview_repository.dart';
import 'package:haqsathi/features/admin/data/supabase_admin_review_repository.dart';
import 'package:haqsathi/features/admin/domain/admin_activity.dart';
import 'package:haqsathi/features/admin/domain/admin_overview.dart';
import 'package:haqsathi/features/admin/domain/admin_review.dart';
import 'package:haqsathi/features/admin/domain/report_moderation.dart';
import 'package:haqsathi/features/admin/presentation/admin_activity_list.dart';
import 'package:haqsathi/features/admin/presentation/admin_overview_screen.dart';
import 'package:haqsathi/features/admin/presentation/admin_reports_screen.dart';
import 'package:haqsathi/features/admin/presentation/admin_review_controller.dart';
import 'package:haqsathi/features/earnings/data/earnings_repository.dart';
import 'package:haqsathi/features/earnings/domain/earnings.dart';
import 'package:haqsathi/features/earnings/presentation/earnings_screen.dart';
import 'package:haqsathi/features/emergency/presentation/emergency_guide_screen.dart';
import 'package:haqsathi/features/lawyer_application/data/supabase_lawyer_application_repository.dart';
import 'package:haqsathi/features/lawyer_application/domain/lawyer_application.dart';
import 'package:haqsathi/features/lawyer_application/presentation/lawyer_application_controller.dart';
import 'package:haqsathi/features/lawyer_profile/data/lawyer_work_repository.dart';
import 'package:haqsathi/features/lawyer_profile/data/supabase_lawyer_profile_repository.dart';
import 'package:haqsathi/features/lawyer_profile/domain/lawyer_profile.dart';
import 'package:haqsathi/features/lawyer_profile/presentation/lawyer_profile_controller.dart';
import 'package:haqsathi/features/lawyer_profile/presentation/lawyer_work_screen.dart';
import 'package:haqsathi/features/profile/data/citizen_history_repository.dart';
import 'package:haqsathi/features/profile/data/supabase_citizen_profile_repository.dart';
import 'package:haqsathi/features/profile/domain/citizen_profile.dart';
import 'package:haqsathi/features/profile/presentation/citizen_history_screen.dart';
import 'package:haqsathi/features/profile/presentation/citizen_profile_controller.dart';

import '../support/design_frames.dart';
import '../support/feature_test_harness.dart';
import '../support/profile_fakes.dart';

/// Counts what a screen reads. The answer is still on its way.
mixin _Counting {
  int reads = 0;

  @override
  dynamic noSuchMethod(Invocation invocation) {
    reads++;
    return Completer<Never>().future;
  }
}

class _Profiles with _Counting implements CitizenProfileRepository {}

class _Applications with _Counting implements LawyerApplicationRepository {}

class _History with _Counting implements CitizenHistoryRepository {}

class _LawyerProfiles with _Counting implements LawyerProfileRepository {}

class _Work with _Counting implements LawyerWorkRepository {}

class _Earnings with _Counting implements EarningsRepository {}

class _Reviews with _Counting implements AdminReviewRepository {}

class _Counts with _Counting implements AdminOverviewRepository {}

class _Activity with _Counting implements AdminActivityRepository {}

class _Reports with _Counting implements ReportModerationRepository {}

typedef _Data = (
  String name,
  AccountStatus account,
  ProviderListenable<Object?> data,
  (_Counting, Override) Function() server,
);

final _data = <_Data>[
  (
    'the citizen profile',
    eligibleCitizen,
    citizenProfileControllerProvider,
    () {
      final server = _Profiles();
      return (
        server,
        citizenProfileRepositoryProvider.overrideWithValue(server),
      );
    },
  ),
  (
    'the emergency contact',
    eligibleCitizen,
    emergencyContactProvider,
    () {
      final server = _Profiles();
      return (
        server,
        citizenProfileRepositoryProvider.overrideWithValue(server),
      );
    },
  ),
  (
    'the lawyer application',
    eligibleCitizen,
    lawyerApplicationControllerProvider,
    () {
      final server = _Applications();
      return (
        server,
        lawyerApplicationRepositoryProvider.overrideWithValue(server),
      );
    },
  ),
  (
    'the history',
    eligibleCitizen,
    citizenHistoryProvider('first'),
    () {
      final server = _History();
      return (
        server,
        citizenHistoryRepositoryProvider.overrideWithValue(server),
      );
    },
  ),
  (
    'the lawyer profile',
    verifiedLawyer,
    lawyerProfileControllerProvider,
    () {
      final server = _LawyerProfiles();
      return (
        server,
        lawyerProfileRepositoryProvider.overrideWithValue(server),
      );
    },
  ),
  (
    'the cases',
    verifiedLawyer,
    lawyerWorkProvider((owner: 'first', cases: true)),
    () {
      final server = _Work();
      return (server, lawyerWorkRepositoryProvider.overrideWithValue(server));
    },
  ),
  (
    'the earnings',
    verifiedLawyer,
    earningsSummaryProvider(EarningsPeriod.allTime),
    () {
      final server = _Earnings();
      return (server, earningsRepositoryProvider.overrideWithValue(server));
    },
  ),
  (
    'the applications to review',
    administrator,
    adminReviewControllerProvider,
    () {
      final server = _Reviews();
      return (server, adminReviewRepositoryProvider.overrideWithValue(server));
    },
  ),
  (
    'the number of applications',
    administrator,
    pendingLawyerCountProvider,
    () {
      final server = _Reviews();
      return (server, adminReviewRepositoryProvider.overrideWithValue(server));
    },
  ),
  (
    'the admin figures',
    administrator,
    overviewCountsProvider,
    () {
      final server = _Counts();
      return (
        server,
        adminOverviewRepositoryProvider.overrideWithValue(server),
      );
    },
  ),
  (
    'the activity log',
    administrator,
    recentActivityProvider,
    () {
      final server = _Activity();
      return (
        server,
        adminActivityRepositoryProvider.overrideWithValue(server),
      );
    },
  ),
  (
    'the reports',
    administrator,
    adminReportsProvider,
    () {
      final server = _Reports();
      return (
        server,
        reportModerationRepositoryProvider.overrideWithValue(server),
      );
    },
  ),
];

void main() {
  Future<void> settle() async {
    for (var i = 0; i < 10; i++) {
      await Future<void>.delayed(Duration.zero);
    }
  }

  // Loading again takes a screen's data away until the answer is there, and
  // with it a form and what was typed on it.
  for (final (name, account, data, fake) in _data) {
    test('$name: a renewed session and an unchanged account load nothing '
        'again', () async {
      final session = FakeCitizenSession()..status = account;
      addTearDown(session.events.close);
      final (server, override) = fake();
      final container = ProviderContainer.test(
        overrides: [...signedInOverrides(session), override],
      );
      container.listen(accountResolutionProvider, (_, _) {});
      await settle();
      container.listen<Object?>(data, (_, _) {});
      await settle();
      expect(server.reads, 1);

      session.renewToken(
        expiresAt: DateTime.now().add(const Duration(hours: 1)),
      );
      await settle();
      expect(server.reads, 1, reason: 'after the session was renewed');

      final reads = session.statusReads;
      await container
          .read(accountResolutionProvider.notifier)
          .refreshCurrentAccount();
      await settle();
      expect(session.statusReads, reads + 1);
      expect(server.reads, 1, reason: 'after the account was checked again');
    });
  }
}
