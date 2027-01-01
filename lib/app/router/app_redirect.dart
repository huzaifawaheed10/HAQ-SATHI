import '../../features/auth/domain/session.dart';

/// Pages anyone may open, signed in or not.
bool _isOpenToAll(String path) =>
    path == '/privacy' || path.startsWith('/article/');

bool _isCitizenPage(String path) =>
    const {
      '/rights',
      '/emergency',
      '/lawyers',
      '/history',
      '/profile',
      '/notifications',
      '/sharing',
      '/lawyer-application',
      '/delete-account',
    }.contains(path) ||
    path.startsWith('/lawyers/') ||
    path.startsWith('/shared-case/');

bool _isGuestPage(String path) =>
    const {
      '/rights',
      '/emergency',
      '/lawyers',
      '/history',
      '/profile',
      '/auth',
    }.contains(path) ||
    path.startsWith('/lawyers/');

/// Decides where a person may be. This is convenience only: the database
/// enforces every permission again.
///
/// Returns null to stay on [path]. [loaded] is false until the first session
/// check has finished.
String? redirectFor(
  String path, {
  required bool loaded,
  required Session? session,
  bool guest = false,
  bool registerAsLawyer = false,
}) {
  if (!loaded || _isOpenToAll(path)) return null;

  String? only(bool allowed, String home) => allowed ? null : home;

  if (session == null) {
    return only(_isGuestPage(path), guest ? '/rights' : '/auth');
  }
  if (path == '/new-password') return null;
  final status = session.status;
  if (status == null) {
    return only(
      path == '/account-unavailable' ||
          path == '/rights' ||
          path == '/emergency',
      '/account-unavailable',
    );
  }
  if (!status.isActive) {
    return only(
      path == '/deactivated' || path == '/delete-account',
      '/deactivated',
    );
  }
  if (!status.hasCurrentConsent) {
    return only(
      const {'/consent', '/delete-account', '/sharing'}.contains(path),
      '/consent',
    );
  }
  if (status.role == AccountRole.admin) {
    return only(path == '/admin' || path.startsWith('/admin/'), '/admin');
  }
  if (status.lawyerStatus == LawyerStatus.suspended) {
    return only(
      path == '/suspended' || path == '/delete-account',
      '/suspended',
    );
  }
  if (status.role == AccountRole.lawyer) {
    return only(
      path.startsWith('/lawyer/') ||
          const {
            '/notifications',
            '/sharing',
            '/delete-account',
          }.contains(path),
      '/lawyer/requests',
    );
  }
  return only(
    _isCitizenPage(path),
    registerAsLawyer && status.lawyerStatus == null
        ? '/lawyer-application'
        : '/rights',
  );
}
