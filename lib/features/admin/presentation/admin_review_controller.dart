import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/router/route_access.dart';
import '../../../app/router/signed_in_user.dart';
import '../../account/presentation/account_resolution_controller.dart';
import '../../auth/presentation/authentication_controller.dart';
import '../data/supabase_admin_review_repository.dart';
import '../domain/admin_review.dart';

sealed class AdminReviewState {
  const AdminReviewState();
}

final class AdminReviewLoading extends AdminReviewState {
  const AdminReviewLoading();
}

final class AdminReviewFailure extends AdminReviewState {
  const AdminReviewFailure({this.uncertain = false});
  final bool uncertain;
}

final class AdminReviewReady extends AdminReviewState {
  const AdminReviewReady(this.items, {this.busy = false});
  final List<PendingApplication> items;
  final bool busy;
}

final adminReviewControllerProvider =
    NotifierProvider.autoDispose<AdminReviewController, AdminReviewState>(
      AdminReviewController.new,
    );

final class AdminReviewController extends Notifier<AdminReviewState> {
  int _generation = 0;

  /// The reasons of rejections that were not confirmed, by application. Kept
  /// for the next try only, never stored.
  final _reasons = <String, String>{};

  String? unsentReason(PendingApplication item) => _reasons[item.id];

  String? _owner() => adminReviewOwner(
    ref.read(accountResolutionProvider),
    ref.read(authenticationControllerProvider),
  );
  @override
  AdminReviewState build() {
    final owner = ref.watch(adminOwnerProvider);
    final generation = ++_generation;
    ref.onDispose(() => _generation++);
    if (owner == null) return const AdminReviewFailure();
    unawaited(_load(owner, generation));
    return const AdminReviewLoading();
  }

  bool _current(String owner, int generation) =>
      ref.mounted && _generation == generation && _owner() == owner;
  Future<void> _load(String owner, int generation) async {
    try {
      final items = await ref
          .read(adminReviewRepositoryProvider)
          .pending(owner);
      if (_current(owner, generation)) state = AdminReviewReady(items);
    } catch (_) {
      if (_current(owner, generation)) state = const AdminReviewFailure();
    }
  }

  void retry() {
    final owner = _owner();
    if (owner == null) return;
    state = const AdminReviewLoading();
    unawaited(_load(owner, ++_generation));
  }

  Future<void> decide(
    AdminReviewReady snapshot,
    PendingApplication item, {
    required bool approve,
    String? reason,
  }) async {
    final owner = _owner();
    final trimmed = reason?.trim();
    if (owner == null ||
        !identical(state, snapshot) ||
        snapshot.busy ||
        !snapshot.items.contains(item) ||
        (!approve &&
            (trimmed == null ||
                trimmed.isEmpty ||
                trimmed.runes.length > 1000))) {
      return;
    }
    final generation = ++_generation;
    state = AdminReviewReady(snapshot.items, busy: true);
    if (!approve) _reasons[item.id] = trimmed!;
    try {
      await ref
          .read(adminReviewRepositoryProvider)
          .decide(owner, item, approve: approve, reason: trimmed);
      if (!_current(owner, generation)) return;
      _reasons.remove(item.id);
      state = const AdminReviewLoading();
      await _load(owner, generation);
    } catch (_) {
      if (_current(owner, generation)) {
        state = const AdminReviewFailure(uncertain: true);
      }
    }
  }
}
