import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/router/signed_in_user.dart';
import '../../../core/network/request_limit.dart';
import '../../../core/supabase/supabase_client_provider.dart';

/// Why the signed-in citizen is suspended. Null when the server gives none.
final citizenSuspensionProvider = FutureProvider.autoDispose<String?>((
  ref,
) async {
  if (ref.watch(signedInUserProvider) == null) return null;
  final reason = await ref
      .watch(supabaseClientProvider)
      .rpc<dynamic>('get_my_suspension_reason')
      .retry(enabled: false, requestTimeout: requestLimit);
  return reason is String && reason.trim().isNotEmpty ? reason.trim() : null;
}, retry: (_, _) => null);
