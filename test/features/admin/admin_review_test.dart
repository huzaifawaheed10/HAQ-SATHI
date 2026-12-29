import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/account/data/supabase_account_status_repository.dart';
import 'package:haqsathi/features/account/domain/account_status.dart';
import 'package:haqsathi/features/auth/data/oauth_attempt_store.dart';
import 'package:haqsathi/features/auth/data/supabase_authentication_repository.dart';
import 'package:haqsathi/features/admin/data/supabase_admin_review_repository.dart';
import 'package:haqsathi/features/admin/domain/admin_review.dart';
import 'package:haqsathi/features/admin/presentation/admin_review_controller.dart';

import '../../support/fake_oauth_attempt_store.dart';
import '../../support/profile_fakes.dart';

class FakeReview implements AdminReviewRepository {
  PendingApplication item = PendingApplication(
    id: 'applicant',
    name: 'Synthetic Applicant',
    license: 'ABC',
    council: 'Council',
    city: 'Synthetic City',
    submittedAt: DateTime.utc(2026),
  );
  Completer<List<PendingApplication>>? delayed;
  Completer<void>? decision;
  bool fail = false;
  int calls = 0;
  List<PastDecision> decided = const [];

  /// The photo of a bar card. Without one it cannot be read.
  Uint8List? photo;

  @override
  Future<List<PastDecision>> decisions(String userId, {int most = 5}) async =>
      decided;

  @override
  Future<Uint8List> barCard(String userId, String path) async =>
      photo ?? (throw StateError('no photo'));

  @override
  Future<List<PendingApplication>> pending(String userId) async {
    if (fail) throw Exception('private');
    if (userId == 'second') return [];
    return delayed == null ? [item] : delayed!.future;
  }

  @override
  Future<void> decide(
    String userId,
    PendingApplication application, {
    required bool approve,
    String? reason,
  }) async {
    calls++;
    if (fail) throw Exception('private');
    await decision?.future;
  }
}

void main() {
  late FakeCitizenSession auth;
  late FakeReview repo;
  late ProviderContainer container;
  final provider = adminReviewControllerProvider;
  Future<void> settle() async {
    await Future<void>.delayed(Duration.zero);
    await container.pump();
    await Future<void>.delayed(Duration.zero);
  }

  setUp(() {
    auth = FakeCitizenSession()
      ..status = const AccountStatus(
        role: AccountRole.admin,
        isActive: true,
        lawyerStatus: null,
        requiredConsentVersion: 'privacy-safety-v1',
        hasCurrentConsent: true,
      );
    repo = FakeReview();
    container = ProviderContainer.test(
      overrides: [
        authenticationRepositoryProvider.overrideWithValue(auth),
        accountStatusRepositoryProvider.overrideWithValue(auth),
        oauthAttemptStoreProvider.overrideWithValue(FakeOAuthAttemptStore()),
        adminReviewRepositoryProvider.overrideWithValue(repo),
      ],
    );
    container.listen(provider, (_, _) {});
  });
  tearDown(() => auth.events.close());
  test(
    'duplicate decisions are blocked and successful decision refreshes',
    () async {
      await settle();
      repo.decision = Completer<void>();
      final original = container.read(provider) as AdminReviewReady;
      final future = container
          .read(provider.notifier)
          .decide(original, repo.item, approve: true);
      await container
          .read(provider.notifier)
          .decide(original, repo.item, approve: true);
      expect(repo.calls, 1);
      expect((container.read(provider) as AdminReviewReady).busy, isTrue);
      repo.decision!.complete();
      await future;
      expect(container.read(provider), isA<AdminReviewReady>());
    },
  );
  test('rejection requires a nonempty reason', () async {
    await settle();
    final ready = container.read(provider) as AdminReviewReady;
    await container
        .read(provider.notifier)
        .decide(ready, repo.item, approve: false, reason: '  ');
    expect(repo.calls, 0);
  });
  test('uncertain decision requires queue refresh before retry', () async {
    await settle();
    final ready = container.read(provider) as AdminReviewReady;
    repo.fail = true;
    await container
        .read(provider.notifier)
        .decide(ready, repo.item, approve: true);
    expect((container.read(provider) as AdminReviewFailure).uncertain, isTrue);
    await container
        .read(provider.notifier)
        .decide(ready, repo.item, approve: true);
    expect(repo.calls, 1);
    repo.fail = false;
    container.read(provider.notifier).retry();
    await settle();
    expect(container.read(provider), isA<AdminReviewReady>());
  });
  test('account change discards a late queue response', () async {
    repo.delayed = Completer<List<PendingApplication>>();
    await settle();
    auth.switchTo('second');
    await settle();
    repo.delayed!.complete([repo.item]);
    await settle();
    expect((container.read(provider) as AdminReviewReady).items, isEmpty);
  });
  test('account change discards an in-flight decision response', () async {
    await settle();
    repo.decision = Completer<void>();
    final ready = container.read(provider) as AdminReviewReady;
    final request = container
        .read(provider.notifier)
        .decide(ready, repo.item, approve: true);
    auth.switchTo('second');
    await settle();
    repo.decision!.complete();
    await request;
    await settle();
    expect((container.read(provider) as AdminReviewReady).items, isEmpty);
  });
  test('citizen cannot load administrator queue', () async {
    auth.status = eligibleCitizen;
    auth.switchTo('second');
    await settle();
    expect(container.read(provider), isA<AdminReviewFailure>());
  });
}
