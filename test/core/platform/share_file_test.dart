import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/core/platform/phone_dialog_gate.dart';
import 'package:haqsathi/core/platform/share_file.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('haqsathi/files');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  test('the phone chooses the file and the app to send it with', () async {
    final gate = PhoneDialogGate();
    final calls = <MethodCall>[];
    var pending = false;
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      pending = gate.pending;
      return true;
    });

    expect(await PhoneShareSheet(gate).shareFile('Send to'), isTrue);
    expect(calls.single.method, 'share');
    expect(calls.single.arguments, {'title': 'Send to'});
    // The app does not count as left meanwhile.
    expect(pending, isTrue);
    expect(gate.pending, isFalse);
  });

  test('nothing was chosen', () async {
    messenger.setMockMethodCallHandler(channel, (_) async => false);
    expect(await PhoneShareSheet(PhoneDialogGate()).shareFile(''), isFalse);
  });

  test('a phone without such an app says so', () async {
    messenger.setMockMethodCallHandler(
      channel,
      (_) async => throw PlatformException(code: 'unavailable'),
    );
    await expectLater(
      PhoneShareSheet(PhoneDialogGate()).shareFile(''),
      throwsA(isA<ShareUnavailable>()),
    );
  });

  test('and so does a phone that is not Android', () async {
    await expectLater(
      PhoneShareSheet(PhoneDialogGate()).shareFile(''),
      throwsA(isA<ShareUnavailable>()),
    );
  });
}
