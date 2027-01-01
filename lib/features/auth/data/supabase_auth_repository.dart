import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart' hide Session, AuthUser;

import '../../../core/config/app_config.dart';
import '../../../core/errors/app_exception.dart';
import '../domain/session.dart';

final class SupabaseAuthRepository implements AuthRepository {
  const SupabaseAuthRepository(this._client, {required this.config});

  final SupabaseClient _client;
  final AppConfig config;

  @override
  Stream<AuthUser?> get userChanges => _client.auth.onAuthStateChange
      // A failed background token refresh must not look like a sign-out.
      .handleError((Object _) {})
      .map((state) => _map(state.session?.user))
      .distinct();

  static AuthUser? _map(User? user) => user == null
      ? null
      : AuthUser(
          id: user.id,
          email: user.email,
          method: user.appMetadata['provider'] as String?,
        );

  @override
  Stream<void> get passwordRecoveries => _client.auth.onAuthStateChange
      .handleError((Object _) {})
      .where((state) => state.event == AuthChangeEvent.passwordRecovery);

  @override
  Future<SignInMethods> signInMethods() => guardRemote(() async {
    final response = await http.get(
      Uri.parse('${config.supabaseUrl}/auth/v1/settings'),
      headers: {'apikey': config.supabaseKey},
    );
    if (response.statusCode != 200) {
      throw const AppException(AppErrorKind.unknown);
    }
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    final external = body['external'] as Map<String, dynamic>? ?? const {};
    return SignInMethods(
      social: {
        for (final provider in SocialProvider.values)
          if (external[provider.name] == true) provider,
      },
      email: external['email'] == true,
    );
  });

  @override
  Future<void> signInWithEmail(String email, String password) => guardRemote(
    () => _client.auth.signInWithPassword(email: email, password: password),
  );

  @override
  Future<void> signUpWithEmail(String email, String password, String name) =>
      guardRemote(() async {
        final result = await _client.auth.signUp(
          email: email,
          password: password,
          data: {'full_name': name},
        );
        // Only happens if email confirmation is switched on in Supabase.
        if (result.session == null) {
          throw const AppException(AppErrorKind.emailNotConfirmed);
        }
      });

  @override
  Future<void> signInWithProvider(SocialProvider provider) =>
      guardRemote(() async {
        final opened = await _client.auth.signInWithOAuth(
          switch (provider) {
            SocialProvider.google => OAuthProvider.google,
            SocialProvider.facebook => OAuthProvider.facebook,
          },
          redirectTo: AppConfig.authRedirect,
          authScreenLaunchMode: LaunchMode.externalApplication,
        );
        if (!opened) throw const AppException(AppErrorKind.unknown);
      });

  @override
  Future<void> sendPasswordReset(String email) => guardRemote(
    () => _client.auth.resetPasswordForEmail(
      email,
      redirectTo: AppConfig.authRedirect,
    ),
  );

  @override
  Future<void> setNewPassword(String password) => guardRemote(
    () => _client.auth.updateUser(UserAttributes(password: password)),
  );

  @override
  Future<AccountStatus> fetchStatus() => guardRemote(() async {
    final rows = await _client.rpc<List<dynamic>>('get_my_account_status');
    if (rows.isEmpty) throw const AppException(AppErrorKind.permission);
    final row = rows.first as Map<String, dynamic>;
    return AccountStatus(
      role: AccountRole.values.byName(row['account_role_text'] as String),
      isActive: row['is_active'] as bool,
      lawyerStatus: switch (row['lawyer_status']) {
        final String name => LawyerStatus.values.byName(name),
        _ => null,
      },
      requiredConsentVersion: row['required_consent_version'] as String,
      hasCurrentConsent: row['has_current_consent'] as bool,
    );
  });

  @override
  Future<void> acceptConsent(String version) => guardRemote(
    () => _client.rpc<dynamic>(
      'record_consent_acceptance',
      params: {'p_consent_version': version},
    ),
  );

  @override
  Future<void> deleteAccount() => guardRemote(() async {
    await _client.rpc<dynamic>(
      'delete_my_account',
      params: {'p_confirmation': 'DELETE'},
    );
    // The login no longer exists, so only the local session can be cleared.
    await _client.auth.signOut(scope: SignOutScope.local);
  }, timeout: const Duration(seconds: 40));

  @override
  Future<void> signOut() async {
    try {
      await _client.auth.signOut().timeout(const Duration(seconds: 8));
    } catch (_) {
      // Signing out must work offline; the local session is always removed.
      await _client.auth.signOut(scope: SignOutScope.local);
    }
  }
}
