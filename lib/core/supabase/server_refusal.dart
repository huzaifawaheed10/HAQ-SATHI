import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

final _sqlState = RegExp(r'^[0-9A-Z]{5}$');

/// Whether [error] is the database's or PostgREST's own answer, so the call
/// did not commit. A gateway status, a lost connection or a timeout is not:
/// the outcome then stays unknown.
bool serverRefused(PostgrestException error) {
  final code = error.code ?? '';
  return _sqlState.hasMatch(code) || code.startsWith('PGRST');
}
