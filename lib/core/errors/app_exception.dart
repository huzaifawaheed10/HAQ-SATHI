import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' show ClientException;
import 'package:supabase_flutter/supabase_flutter.dart';

enum AppErrorKind {
  offline,
  permission,
  invalid,
  conflict,
  rateLimited,
  invalidCredentials,
  emailNotConfirmed,
  emailTaken,
  weakPassword,
  unknown,
}

/// The only error type that reaches the UI. Server details are never shown.
final class AppException implements Exception {
  const AppException(this.kind);

  final AppErrorKind kind;

  @override
  String toString() => 'AppException(${kind.name})';
}

/// Runs a remote call with a timeout and converts every failure.
Future<T> guardRemote<T>(
  Future<T> Function() call, {
  Duration timeout = const Duration(seconds: 20),
}) async {
  try {
    return await call().timeout(timeout);
  } on AppException {
    rethrow;
  } catch (error) {
    throw AppException(classifyError(error));
  }
}

AppErrorKind classifyError(Object error) {
  return switch (error) {
    SocketException() ||
    TimeoutException() ||
    ClientException() ||
    HandshakeException() ||
    AuthRetryableFetchException() => AppErrorKind.offline,
    AuthException(:final code, :final statusCode) => switch (code) {
      'invalid_credentials' => AppErrorKind.invalidCredentials,
      'email_not_confirmed' => AppErrorKind.emailNotConfirmed,
      'user_already_exists' || 'email_exists' => AppErrorKind.emailTaken,
      'weak_password' => AppErrorKind.weakPassword,
      _ when statusCode == '429' => AppErrorKind.rateLimited,
      _ => AppErrorKind.unknown,
    },
    PostgrestException(:final code) => switch (code) {
      '42501' || '28000' || 'PGRST301' || 'PGRST303' => AppErrorKind.permission,
      '22023' || '23514' || '23502' || '22001' => AppErrorKind.invalid,
      '55000' || '23505' => AppErrorKind.conflict,
      _ => AppErrorKind.unknown,
    },
    _ => AppErrorKind.unknown,
  };
}
