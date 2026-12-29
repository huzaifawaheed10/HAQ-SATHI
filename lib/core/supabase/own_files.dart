import 'package:supabase_flutter/supabase_flutter.dart';

import '../network/request_limit.dart';

/// The files of [userId] in [bucket], by their whole names. A person's files
/// lie in a folder with the own id, those of a case one folder below. The
/// server lists at most a hundred at a time.
Future<List<String>> ownFiles(StorageFileApi bucket, String userId) async {
  final names = <String>[];
  for (final item in await bucket.list(path: userId).timeout(requestLimit)) {
    final path = '$userId/${item.name}';
    if (item.id != null) {
      names.add(path);
      continue;
    }
    // A folder.
    for (final file in await bucket.list(path: path).timeout(requestLimit)) {
      names.add('$path/${file.name}');
    }
  }
  return names;
}
