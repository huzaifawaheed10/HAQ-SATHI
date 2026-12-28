import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Whether something of the phone is open in front of the app, because the app
/// asked for it: the question about the location, the speech recognition or
/// the choice of a file. The app then does not count as left.
final phoneDialogGateProvider = Provider<PhoneDialogGate>(
  (ref) => PhoneDialogGate(),
);

final class PhoneDialogGate {
  bool _pending = false;
  bool get pending => _pending;
  void Function()? onRelease;

  bool begin() {
    if (_pending) return false;
    _pending = true;
    return true;
  }

  void finish() {
    if (!_pending) return;
    _pending = false;
    onRelease?.call();
  }

  /// Runs [task] with the gate held. Another holder keeps it.
  Future<T> during<T>(Future<T> Function() task) async {
    final mine = begin();
    try {
      return await task();
    } finally {
      if (mine) finish();
    }
  }
}
