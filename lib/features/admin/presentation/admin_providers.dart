import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/supabase/supabase_client_provider.dart';
import '../../auth/domain/session.dart';
import '../../auth/presentation/session_providers.dart';
import '../data/supabase_admin_repository.dart';
import '../domain/admin.dart';

/// Watching the user here drops every admin result when the account changes.
final adminRepositoryProvider = Provider<AdminRepository>((ref) {
  ref.watch(userIdProvider);
  return SupabaseAdminRepository(ref.watch(supabaseClientProvider));
});

final adminOverviewProvider = FutureProvider.autoDispose<AdminOverview>(
  (ref) => ref.watch(adminRepositoryProvider).overview(),
);

final adminApplicationsProvider = FutureProvider.autoDispose
    .family<List<ApplicationSummary>, LawyerStatus>(
      (ref, status) => ref.watch(adminRepositoryProvider).applications(status),
    );

final adminApplicationProvider = FutureProvider.autoDispose
    .family<ApplicationDetail, String>(
      (ref, id) => ref.watch(adminRepositoryProvider).application(id),
    );

final adminReportsProvider = FutureProvider.autoDispose
    .family<List<LawyerReport>, ReportStatus>(
      (ref, status) => ref.watch(adminRepositoryProvider).reports(status),
    );

final adminAuditProvider = FutureProvider.autoDispose<List<AuditEvent>>(
  (ref) => ref.watch(adminRepositoryProvider).audit(),
);

final adminArticlesProvider = FutureProvider.autoDispose<List<ArticleVersion>>(
  (ref) => ref.watch(adminRepositoryProvider).articles(),
);

final adminGuidesProvider = FutureProvider.autoDispose<List<GuideVersion>>(
  (ref) => ref.watch(adminRepositoryProvider).guides(),
);

final adminHelplinesProvider = FutureProvider.autoDispose<List<HelplineRecord>>(
  (ref) => ref.watch(adminRepositoryProvider).helplines(),
);
