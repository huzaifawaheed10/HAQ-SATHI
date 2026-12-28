import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/storage/phone_copy.dart';
import '../domain/lawyer_search.dart';

final savedFiltersStoreProvider = Provider((ref) => const SavedFiltersStore());

/// The last filters a citizen applied, only on this phone.
final class SavedFiltersStore {
  const SavedFiltersStore([this._preferences]);
  final SharedPreferencesAsync? _preferences;
  static const key = 'haqsathi.lawyer_filters.v1';

  PhoneCopy get _copy => PhoneCopy(key, _preferences);

  Future<List<LawyerFilters>> read() async =>
      await _copy.read(LawyerFilters.fromJson) ?? const [];

  Future<void> write(List<LawyerFilters> filters) =>
      _copy.write([for (final one in filters) one.toJson()]);

  Future<void> clear() => _copy.clear();
}
