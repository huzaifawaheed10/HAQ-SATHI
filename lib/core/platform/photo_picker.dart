import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'phone_dialog_gate.dart';

/// The phone has no app to choose a photo with, or the photo cannot be read.
final class PhotoUnavailable implements Exception {
  const PhotoUnavailable();
}

/// Lets the person choose one photo of the phone.
abstract interface class PhotoPicker {
  /// A smaller copy as a JPEG, without the place and the time that a camera
  /// writes into a photo. Null when none was chosen. Throws
  /// [PhotoUnavailable].
  Future<Uint8List?> choose();
}

final photoPickerProvider = Provider<PhotoPicker>(
  (ref) => PhonePhotoPicker(ref.watch(phoneDialogGateProvider)),
);

final class PhonePhotoPicker implements PhotoPicker {
  const PhonePhotoPicker(this._gate);
  final PhoneDialogGate _gate;
  static const _channel = MethodChannel('haqsathi/photo');

  @override
  Future<Uint8List?> choose() => _gate.during(() async {
    try {
      return await _channel.invokeMethod<Uint8List>('choose');
    } on PlatformException {
      throw const PhotoUnavailable();
    } on MissingPluginException {
      throw const PhotoUnavailable();
    }
  });
}
