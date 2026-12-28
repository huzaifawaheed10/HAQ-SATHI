import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/network/request_limit.dart';
import '../../../core/storage/phone_copy.dart';
import '../../../core/supabase/supabase_client_provider.dart';
import '../domain/helpline.dart';

final helplineRepositoryProvider = Provider<HelplineRepository>(
  (ref) => SupabaseHelplineRepository(() => ref.read(supabaseClientProvider)),
);

/// Everybody may read the helplines, also without an account.
final class SupabaseHelplineRepository implements HelplineRepository {
  SupabaseHelplineRepository(
    this._client, [
    SharedPreferencesAsync? preferences,
  ]) : _copy = PhoneCopy('haqsathi.helplines.v1', preferences);
  final SupabaseClient Function() _client;
  final PhoneCopy _copy;

  static Helpline _helpline(Map<String, dynamic> row) => Helpline(
    id: row['id'] as String,
    nameEn: row['name_en'] as String,
    nameUr: row['name_ur'] as String,
    phone: row['phone'] as String,
    area: row['jurisdiction'] as String,
    source: row['source_url'] as String,
    noteEn: row['note_en'] as String?,
    noteUr: row['note_ur'] as String?,
  );

  @override
  Future<List<Helpline>?> onPhone() => _copy.read(_helpline);

  @override
  Future<List<Helpline>> load() async {
    final rows = await _client()
        .from('helplines')
        .select(
          'id,name_en,name_ur,phone,jurisdiction,source_url,note_en,note_ur',
        )
        .eq('active', true)
        .order('created_at', ascending: true)
        .retry(enabled: false, requestTimeout: requestLimit);
    final lines = rows.map(_helpline).toList(growable: false);
    await _copy.write(rows);
    return lines;
  }
}
