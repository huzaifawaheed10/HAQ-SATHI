/// What a notice is about.
enum NoticeKind {
  applicationDecided('lawyer_application_decided'),
  requestReceived('consultation_received'),
  requestAnswered('consultation_decided'),
  requestCancelled('consultation_cancelled'),
  caseShared('case_shared'),
  sharingStopped('case_sharing_withdrawn'),
  stageChanged('case_stage_changed'),
  updateShared('case_update_shared'),

  /// The other person of an accepted request was suspended or left.
  contactUnavailable('contact_unavailable');

  const NoticeKind(this.raw);

  /// Its name on the server.
  final String raw;

  /// Null for a kind that is newer than this app.
  static NoticeKind? parse(Object? raw) {
    for (final kind in values) {
      if (kind.raw == raw) return kind;
    }
    return null;
  }
}

/// One thing the server tells a person. It holds no names and no titles.
final class Notice {
  const Notice({
    required this.id,
    required this.kind,
    required this.at,
    this.isNew = false,
  });
  final String id;
  final NoticeKind? kind;
  final DateTime at;

  /// Not shown to this person yet.
  final bool isNew;
}

abstract interface class NoticesRepository {
  /// The last notices of [owner], the newest first.
  Future<List<Notice>> load(String owner);

  /// Keeps on the server that [owner] has seen the notices with these [ids].
  Future<void> markRead(String owner, List<String> ids);
}
