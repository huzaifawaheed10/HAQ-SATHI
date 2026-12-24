import 'package:haqsathi/features/phone_sharing/domain/phone_sharing.dart';

/// Holds one request. [load] and [send] can be replaced to fail or wait.
final class FakePhoneSharing implements PhoneSharingRepository {
  FakePhoneSharing({
    this.connected = true,
    this.canShare = true,
    this.hasPhone = true,
    this.otherPhone,
    this.canEnd = false,
  });
  final bool connected;
  final bool canShare;
  final bool hasPhone;
  String? otherPhone;
  bool canEnd;
  bool shares = false;
  int ends = 0;
  Future<void> Function()? onEnd;
  int loads = 0;

  /// Who asked about which request, as 'user/request', each once.
  final asked = <String>[];
  final sent = <bool>[];
  Future<void> Function()? onLoad;
  Future<void> Function(bool share)? onSend;

  @override
  Future<PhoneSharing?> load(String userId, String requestId) async {
    loads++;
    if (!asked.contains('$userId/$requestId')) asked.add('$userId/$requestId');
    await onLoad?.call();
    if (!connected) return null;
    return PhoneSharing(
      canShare: canShare,
      hasPhone: hasPhone,
      sharesPhone: shares,
      otherPhone: otherPhone,
      canEnd: canEnd,
    );
  }

  @override
  Future<void> end(String userId, String requestId) async {
    ends++;
    if (onEnd case final end?) return end();
    canEnd = false;
  }

  @override
  Future<void> setSharing(
    String userId,
    String requestId, {
    required bool share,
  }) async {
    sent.add(share);
    if (onSend case final send?) return send(share);
    shares = share;
  }
}
