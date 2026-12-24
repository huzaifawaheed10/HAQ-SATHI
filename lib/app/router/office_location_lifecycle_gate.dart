import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Coordinates one foreground permission flow with the normal resume refresh.
/// No location or account information is retained here.
final officeLocationLifecycleGateProvider =
    Provider<OfficeLocationLifecycleGate>(
      (ref) => OfficeLocationLifecycleGate(),
    );

final class OfficeLocationLifecycleGate {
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
}
