import 'package:haqsathi/features/notices/domain/notice.dart';

/// Holds the notices of one person.
class FakeNotices implements NoticesRepository {
  FakeNotices([this.notices = const []]);

  List<Notice> notices;
  Object? loadError;
  Object? markError;
  int loads = 0;

  /// The ids of each call that marked some as read.
  final marked = <List<String>>[];

  @override
  Future<List<Notice>> load(String owner) async {
    loads++;
    if (loadError case final error?) throw error;
    return notices;
  }

  @override
  Future<void> markRead(String owner, List<String> ids) async {
    marked.add(ids);
    if (markError case final error?) throw error;
    notices = [
      for (final notice in notices)
        ids.contains(notice.id)
            ? Notice(id: notice.id, kind: notice.kind, at: notice.at)
            : notice,
    ];
  }
}

Notice newNotice(String id, NoticeKind? kind, {DateTime? at}) =>
    Notice(id: id, kind: kind, at: at ?? DateTime.now(), isNew: true);
