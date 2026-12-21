import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/router/route_access.dart';
import '../../account/presentation/account_resolution_controller.dart';
import '../../auth/presentation/authentication_controller.dart';
import '../data/question_history_repository.dart';

enum HistoryDeletion { idle, deleting, deleted, unconfirmed }

final questionHistoryControllerProvider =
    NotifierProvider.autoDispose<QuestionHistoryController, HistoryDeletion>(
      QuestionHistoryController.new,
    );

final class QuestionHistoryController extends Notifier<HistoryDeletion> {
  @override
  HistoryDeletion build() {
    ref.watch(accountResolutionProvider);
    ref.watch(authenticationControllerProvider);
    return HistoryDeletion.idle;
  }

  Future<void> delete() async {
    final scope = ref;
    final owner = citizenProfileOwner(
      scope.read(accountResolutionProvider),
      scope.read(authenticationControllerProvider),
    );
    if (owner == null || state == HistoryDeletion.deleting) return;
    state = HistoryDeletion.deleting;
    try {
      final count = await scope
          .read(questionHistoryRepositoryProvider)
          .deleteForCitizen(owner);
      if (!_current(scope, owner)) return;
      // A zero-row response may mean an empty history or a policy denial.
      state = count > 0 ? HistoryDeletion.deleted : HistoryDeletion.unconfirmed;
    } catch (_) {
      if (_current(scope, owner)) state = HistoryDeletion.unconfirmed;
    }
  }

  bool _current(Ref scope, String owner) =>
      scope.mounted &&
      citizenProfileOwner(
            scope.read(accountResolutionProvider),
            scope.read(authenticationControllerProvider),
          ) ==
          owner;
}
