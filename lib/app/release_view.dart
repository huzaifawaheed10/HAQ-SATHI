import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Whether parts of the design that do not work yet are shown, marked "Not
/// connected yet". Never in a release.
final showUnfinishedProvider = Provider<bool>((ref) => !kReleaseMode);
