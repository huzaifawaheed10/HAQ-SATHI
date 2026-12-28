import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'phone_dialog_gate.dart';

/// The phone has no app to choose a file with, or the file cannot be sent.
final class ShareUnavailable implements Exception {
  const ShareUnavailable();
}

/// Sends a file of the phone with another app, such as WhatsApp. HaqSathi
/// neither reads nor keeps it.
abstract interface class ShareSheet {
  /// Lets the person choose a PDF or a picture and opens the phone's share
  /// sheet with it, under [title]. False when no file was chosen. Throws
  /// [ShareUnavailable].
  Future<bool> shareFile(String title);
}

final shareSheetProvider = Provider<ShareSheet>(
  (ref) => PhoneShareSheet(ref.watch(phoneDialogGateProvider)),
);

final class PhoneShareSheet implements ShareSheet {
  const PhoneShareSheet(this._gate);
  final PhoneDialogGate _gate;
  static const _channel = MethodChannel('haqsathi/files');

  @override
  Future<bool> shareFile(String title) => _gate.during(() async {
    try {
      return await _channel.invokeMethod<bool>('share', {'title': title}) ??
          false;
    } on PlatformException {
      throw const ShareUnavailable();
    } on MissingPluginException {
      throw const ShareUnavailable();
    }
  });
}
