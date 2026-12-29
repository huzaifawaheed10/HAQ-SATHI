import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/core/platform/phone_dialog_gate.dart';
import 'package:haqsathi/core/platform/photo_picker.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('haqsathi/photo');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  test('gives the copy that the phone made', () async {
    final gate = PhoneDialogGate();
    var pending = false;
    messenger.setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'choose');
      pending = gate.pending;
      return Uint8List.fromList([1, 2, 3]);
    });

    expect(await PhonePhotoPicker(gate).choose(), [1, 2, 3]);
    // The app does not count as left meanwhile.
    expect(pending, isTrue);
    expect(gate.pending, isFalse);
  });

  test('nothing was chosen', () async {
    messenger.setMockMethodCallHandler(channel, (_) async => null);
    expect(await PhonePhotoPicker(PhoneDialogGate()).choose(), isNull);
  });

  test('a photo that cannot be read, and a phone without the choice', () async {
    messenger.setMockMethodCallHandler(
      channel,
      (_) async => throw PlatformException(code: 'unavailable'),
    );
    await expectLater(
      PhonePhotoPicker(PhoneDialogGate()).choose(),
      throwsA(isA<PhotoUnavailable>()),
    );
    messenger.setMockMethodCallHandler(channel, null);
    await expectLater(
      PhonePhotoPicker(PhoneDialogGate()).choose(),
      throwsA(isA<PhotoUnavailable>()),
    );
  });
}
