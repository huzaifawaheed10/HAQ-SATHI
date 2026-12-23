import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/account/data/supabase_account_status_repository.dart';
import 'package:haqsathi/features/account/domain/account_status.dart';
import 'package:haqsathi/features/account/presentation/account_resolution_controller.dart';
import 'package:haqsathi/features/auth/data/supabase_authentication_repository.dart';
import 'package:haqsathi/features/auth/domain/authentication_repository.dart';
import 'package:haqsathi/features/auth/data/oauth_attempt_store.dart';
import 'package:haqsathi/features/auth/presentation/authentication_controller.dart';

import '../../support/fake_oauth_attempt_store.dart';

class FakeAuth implements AuthenticationRepository {
  final events = StreamController<AuthenticationEvent>.broadcast(sync: true);
  Completer<AuthenticationIdentity?>? restoration;
  @override
  Stream<AuthenticationEvent> get changes => events.stream;
  @override
  Future<AuthenticationIdentity?> restoreSession() =>
      restoration?.future ?? Future.value(null);
  @override
  Future<void> signOut() async {}
  @override
  Future<void> startSignIn(AuthenticationProvider provider) async {}
}

class FakeAccounts implements AccountStatusRepository {
  final calls = <Completer<AccountStatus>>[];
  @override
  Future<AccountStatus> getMyAccountStatus() {
    final call = Completer<AccountStatus>();
    calls.add(call);
    return call.future;
  }
}

const citizen = AccountStatus(
  role: AccountRole.citizen,
  isActive: true,
  lawyerStatus: null,
  requiredConsentVersion: 'privacy-safety-v1',
  hasCurrentConsent: true,
);

void main() {
  late FakeAuth auth;
  late FakeAccounts accounts;
  late ProviderContainer container;
  late ProviderSubscription<AccountResolutionState> subscription;
  Future<void> settle() => Future<void>.delayed(Duration.zero);

  setUp(() {
    auth = FakeAuth();
    accounts = FakeAccounts();
    container = ProviderContainer(
      overrides: [
        authenticationRepositoryProvider.overrideWithValue(auth),
        oauthAttemptStoreProvider.overrideWithValue(FakeOAuthAttemptStore()),
        accountStatusRepositoryProvider.overrideWithValue(accounts),
      ],
    );
    subscription = container.listen(
      accountResolutionProvider,
      (_, _) {},
      fireImmediately: true,
    );
  });

  tearDown(() async {
    subscription.close();
    container.dispose();
    await auth.events.close();
  });

  test('signed-out restoration avoids the status RPC', () async {
    await settle();
    expect(container.read(accountResolutionProvider), isA<AccountSignedOut>());
    expect(accounts.calls, isEmpty);
  });

  test('restored session loads account status before becoming ready', () async {
    final restoredAuth = FakeAuth()
      ..restoration = Completer<AuthenticationIdentity?>();
    final restoredAccounts = FakeAccounts();
    final restoredContainer = ProviderContainer(
      overrides: [
        authenticationRepositoryProvider.overrideWithValue(restoredAuth),
        oauthAttemptStoreProvider.overrideWithValue(FakeOAuthAttemptStore()),
        accountStatusRepositoryProvider.overrideWithValue(restoredAccounts),
      ],
    );
    final listener = restoredContainer.listen(
      accountResolutionProvider,
      (_, _) {},
    );
    expect(
      restoredContainer.read(accountResolutionProvider),
      isA<AccountLoading>(),
    );
    restoredAuth.restoration!.complete(
      const AuthenticationIdentity('restored-user'),
    );
    await settle();
    expect(restoredAccounts.calls, hasLength(1));
    expect(
      restoredContainer.read(accountResolutionProvider),
      isA<AccountLoading>(),
    );
    restoredAccounts.calls.single.complete(citizen);
    await settle();
    expect(
      (restoredContainer.read(
        accountResolutionProvider,
      ) as AccountReady).userId,
      'restored-user',
    );
    listener.close();
    restoredContainer.dispose();
    await restoredAuth.events.close();
  });

  test('authenticated event resolves account status before ready', () async {
    await settle();
    auth.events.add(
      const AuthenticationEvent.authenticated(AuthenticationIdentity('user-a')),
    );
    expect(container.read(accountResolutionProvider), isA<AccountLoading>());
    await settle();
    expect(accounts.calls, hasLength(1));
    accounts.calls.single.complete(citizen);
    await settle();
    final ready = container.read(accountResolutionProvider) as AccountReady;
    expect(ready.userId, 'user-a');
    expect(ready.account.role, AccountRole.citizen);
  });

  test('failed status fetch is recoverable and retry resolves again', () async {
    await settle();
    auth.events.add(
      const AuthenticationEvent.authenticated(AuthenticationIdentity('user-a')),
    );
    await settle();
    accounts.calls.single.completeError(Exception('private backend detail'));
    await settle();
    expect(
      container.read(accountResolutionProvider),
      isA<AccountResolutionError>(),
    );
    container.read(accountResolutionProvider.notifier).retry();
    expect(container.read(accountResolutionProvider), isA<AccountLoading>());
    accounts.calls.last.complete(citizen);
    await settle();
    expect(container.read(accountResolutionProvider), isA<AccountReady>());
  });

  test('identity changes and sign-out discard stale results', () async {
    await settle();
    auth.events.add(
      const AuthenticationEvent.authenticated(AuthenticationIdentity('user-a')),
    );
    await settle();
    auth.events.add(
      const AuthenticationEvent.authenticated(AuthenticationIdentity('user-b')),
    );
    await settle();
    accounts.calls.first.complete(citizen);
    await settle();
    expect(container.read(accountResolutionProvider), isA<AccountLoading>());
    accounts.calls.last.complete(citizen);
    await settle();
    expect(
      (container.read(accountResolutionProvider) as AccountReady).userId,
      'user-b',
    );
    auth.events.add(
      const AuthenticationEvent.authenticated(AuthenticationIdentity('user-b')),
    );
    await settle();
    auth.events.add(const AuthenticationEvent.signedOut());
    accounts.calls.last.complete(citizen);
    await settle();
    expect(container.read(accountResolutionProvider), isA<AccountSignedOut>());
  });

  test('token refresh re-resolves server authority', () async {
    await settle();
    auth.events.add(
      const AuthenticationEvent.authenticated(AuthenticationIdentity('user-a')),
    );
    await settle();
    accounts.calls.single.complete(citizen);
    await settle();
    auth.events.add(
      const AuthenticationEvent.authenticated(AuthenticationIdentity('user-a')),
    );
    expect(container.read(accountResolutionProvider), isA<AccountLoading>());
    await settle();
    accounts.calls.last.complete(
      const AccountStatus(
        role: AccountRole.citizen,
        isActive: false,
        lawyerStatus: null,
        requiredConsentVersion: 'privacy-safety-v1',
        hasCurrentConsent: false,
      ),
    );
    await settle();
    expect(
      (container.read(
        accountResolutionProvider,
      ) as AccountReady).account.isActive,
      isFalse,
    );
    expect(accounts.calls, hasLength(2));
  });

  Future<void> signInReady() async {
    await settle();
    auth.events.add(
      const AuthenticationEvent.authenticated(AuthenticationIdentity('user-a')),
    );
    await settle();
    accounts.calls.single.complete(citizen);
    await settle();
  }

  test('a change in the same session rechecks without loading', () async {
    await signInReady();
    // Using a registration choice re-emits the same signed-in user.
    await container
        .read(authenticationControllerProvider.notifier)
        .clearRegistrationIntent();
    expect(container.read(accountResolutionProvider), isA<AccountReady>());
    expect(accounts.calls, hasLength(2));
    accounts.calls.last.complete(
      const AccountStatus(
        role: AccountRole.citizen,
        isActive: false,
        lawyerStatus: null,
        requiredConsentVersion: 'privacy-safety-v1',
        hasCurrentConsent: true,
      ),
    );
    await settle();
    expect(
      (container.read(
        accountResolutionProvider,
      ) as AccountReady).account.isActive,
      isFalse,
    );
  });

  test('a recheck without an answer keeps the ready account', () async {
    await signInReady();
    final before = container.read(accountResolutionProvider);
    container.read(accountResolutionProvider.notifier).refreshCurrentAccount();
    accounts.calls.last.completeError(const AccountUnanswered());
    await settle();
    expect(container.read(accountResolutionProvider), same(before));
  });

  test('a recheck that finds nothing new tells no one', () async {
    await signInReady();
    final states = <AccountResolutionState>[];
    final listener = container.listen(
      accountResolutionProvider,
      (_, next) => states.add(next),
    );
    addTearDown(listener.close);
    container.read(accountResolutionProvider.notifier).refreshCurrentAccount();
    accounts.calls.last.complete(
      AccountStatus(
        role: citizen.role,
        isActive: citizen.isActive,
        lawyerStatus: citizen.lawyerStatus,
        requiredConsentVersion: citizen.requiredConsentVersion,
        hasCurrentConsent: citizen.hasCurrentConsent,
      ),
    );
    await settle();
    expect(states, isEmpty);
  });

  test('a recheck the server refuses takes the account away', () async {
    await signInReady();
    container.read(accountResolutionProvider.notifier).refreshCurrentAccount();
    accounts.calls.last.completeError(Exception('refused'));
    await settle();
    expect(
      container.read(accountResolutionProvider),
      isA<AccountResolutionError>(),
    );
  });

  test('a first check without an answer is an error', () async {
    await settle();
    auth.events.add(
      const AuthenticationEvent.authenticated(AuthenticationIdentity('user-a')),
    );
    await settle();
    accounts.calls.single.completeError(const AccountUnanswered());
    await settle();
    expect(
      container.read(accountResolutionProvider),
      isA<AccountResolutionError>(),
    );
  });

  test('a recheck says when it is done', () async {
    await signInReady();
    var done = false;
    unawaited(
      container
          .read(accountResolutionProvider.notifier)
          .refreshCurrentAccount()
          .then((_) => done = true),
    );
    await settle();
    expect(done, isFalse);
    accounts.calls.last.complete(citizen);
    await settle();
    expect(done, isTrue);
  });

  test('refresh keeps the ready account; retry loads it again', () async {
    await signInReady();
    final notifier = container.read(accountResolutionProvider.notifier);
    notifier.refreshCurrentAccount();
    expect(container.read(accountResolutionProvider), isA<AccountReady>());
    expect(accounts.calls, hasLength(2));
    accounts.calls.last.complete(citizen);
    await settle();
    notifier.retry();
    expect(container.read(accountResolutionProvider), isA<AccountLoading>());
    expect(accounts.calls, hasLength(3));
  });
}
