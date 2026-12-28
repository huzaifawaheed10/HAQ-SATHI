import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/connectivity/connectivity_status.dart';
import '../../../app/router/signed_in_user.dart';
import '../../account/presentation/account_resolution_controller.dart';
import '../data/question_repository.dart';
import '../domain/asked_question.dart';

/// Saves what a citizen asked, with the numbers of the [articles] that
/// matched. Guests, lawyers and administrators have no history of questions.
Future<void> keepQuestion(
  WidgetRef ref,
  String text,
  List<String> articles,
) async {
  final repository = ref.read(questionRepositoryProvider);
  var owner = ref.read(citizenOwnerProvider);
  if (owner == null) {
    final account = ref.read(accountResolutionProvider);
    if (account is AccountReady || account is AccountSignedOut) return;
    // Without internet the account is not known yet. The questions that are
    // already on this phone tell which citizen uses it.
    final user = ref.read(signedInUserProvider);
    owner = await repository.ownerOnPhone();
    if (owner == null || (user != null && user != owner)) return;
  }
  await repository.save(owner, text, articles, askedAt: DateTime.now());
}

/// The questions a citizen asked, the newest first. Without internet the ones
/// on this phone.
final savedQuestionsProvider = FutureProvider.autoDispose
    .family<List<AskedQuestion>, String>((ref, owner) {
      if (ref.watch(citizenOwnerProvider) != owner) {
        throw StateError('Account unavailable');
      }
      return ref.watch(questionRepositoryProvider).load(owner);
    }, retry: (_, _) => null);

/// Sends the questions that waited for the internet as soon as there is one.
final questionSyncProvider = Provider<void>((ref) {
  final owner = ref.watch(citizenOwnerProvider);
  final online = ref.watch(onlineStatusProvider).value ?? false;
  if (owner == null || !online) return;
  unawaited(
    ref
        .read(questionRepositoryProvider)
        .sendWaiting(owner)
        .catchError((Object _) {}),
  );
});
