import 'dart:async';

import 'package:haqsathi/features/admin/domain/verified_lawyer.dart';
import 'package:haqsathi/features/admin/domain/admin_activity.dart';
import 'package:haqsathi/features/admin/domain/admin_overview.dart';
import 'package:haqsathi/features/admin/domain/admin_review.dart';
import 'package:haqsathi/features/admin/domain/report_moderation.dart';
import 'package:haqsathi/features/discovery/domain/lawyer_directory.dart';
import 'package:haqsathi/features/earnings/domain/earnings.dart';
import 'package:haqsathi/features/lawyer_application/domain/lawyer_application.dart';
import 'package:haqsathi/features/lawyer_profile/data/lawyer_work_repository.dart';
import 'package:haqsathi/features/lawyer_profile/domain/lawyer_profile.dart';
import 'package:haqsathi/features/notices/domain/notice.dart';
import 'package:haqsathi/features/profile/data/citizen_history_repository.dart';
import 'package:haqsathi/features/profile/domain/citizen_profile.dart';

/// A server that never gives any data. It counts what is asked of it.
mixin SilentServer {
  int reads = 0;

  /// How every call fails. While it is not set, the answer is still on its
  /// way.
  Object? error;

  @override
  dynamic noSuchMethod(Invocation invocation) {
    reads++;
    if (error case final error?) return Future<Never>.error(error);
    return Completer<Never>().future;
  }
}

class SilentProfiles with SilentServer implements CitizenProfileRepository {}

class SilentApplications
    with SilentServer
    implements LawyerApplicationRepository {}

class SilentHistory with SilentServer implements CitizenHistoryRepository {}

class SilentDirectory with SilentServer implements LawyerDirectoryRepository {}

class SilentPortfolios with SilentServer implements LawyerPortfolioRepository {}

class SilentLawyerProfiles
    with SilentServer
    implements LawyerProfileRepository {}

class SilentWork with SilentServer implements LawyerWorkRepository {}

class SilentEarnings with SilentServer implements EarningsRepository {}

class SilentNotices with SilentServer implements NoticesRepository {}

class SilentReviews with SilentServer implements AdminReviewRepository {}

class SilentFigures with SilentServer implements AdminOverviewRepository {}

class SilentActivity with SilentServer implements AdminActivityRepository {}

class SilentVerified with SilentServer implements VerifiedLawyersRepository {}

class SilentReports with SilentServer implements ReportModerationRepository {}
