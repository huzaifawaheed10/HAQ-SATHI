import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/admin/presentation/admin_overview_screen.dart';
import '../../features/notices/presentation/notices_provider.dart';
import '../../l10n/generated/app_localizations.dart';
import '../router/route_access.dart';
import '../router/signed_in_user.dart';
import 'haq_picture.dart';
import 'leave_scope.dart';
import 'profile_button.dart';

/// A brass bell with the number of new notices, which it opens. For an
/// administrator it counts the applications and reports that wait.
class BellButton extends ConsumerStatefulWidget {
  const BellButton({super.key, this.gap = 8});

  /// Between what stands before it and the area to tap.
  final double gap;

  @override
  ConsumerState<BellButton> createState() => _BellButtonState();
}

class _BellButtonState extends ConsumerState<BellButton> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _look);
    // The page before had its number.
    unawaited(Future.microtask(_look));
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  String? get _person =>
      ref.read(citizenOwnerProvider) ?? ref.read(lawyerOwnerProvider);

  void _look() {
    if (!mounted) return;
    void again(FutureProvider<Object?> what) {
      if (!ref.read(what).isLoading) ref.invalidate(what);
    }

    if (_person case final person?) {
      again(noticesProvider(person));
    } else if (ref.read(adminOwnerProvider) != null) {
      again(pendingLawyerCountProvider);
      again(overviewCountsProvider);
    }
  }

  void _openNotices() {
    final path = ref.read(citizenOwnerProvider) != null
        ? citizenNoticesPath
        : lawyerNoticesPath;
    // It also stands on the list itself.
    if (GoRouterState.of(context).uri.path == path) return _look();
    unawaited(context.push(path));
  }

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final person =
        ref.watch(citizenOwnerProvider) ?? ref.watch(lawyerOwnerProvider);
    final String name;
    final int count;
    final VoidCallback open;
    if (person != null) {
      name = text.noticesTitle;
      count = newNotices(ref, person);
      open = _openNotices;
    } else if (ref.watch(adminOwnerProvider) != null) {
      final lawyers = ref.watch(pendingLawyerCountProvider).value ?? 0;
      final reports = ref.watch(overviewCountsProvider).value?.openReports ?? 0;
      name = text.bellAdmin;
      count = lawyers + reports;
      open = () => unawaited(
        LeaveScope.openTab(
          context,
          lawyers > 0 ? adminReviewPath : adminReportsPath,
        ),
      );
    } else {
      return const SizedBox.shrink();
    }
    return MedalButton(
      gap: widget.gap,
      tooltip: name,
      label: count == 0 ? name : '$name, ${text.noticesNew(count)}',
      count: count,
      onTap: open,
      child: const Center(child: HaqPicture('bell', size: 28)),
    );
  }
}
