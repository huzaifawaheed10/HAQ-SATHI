import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/discovery/data/consultation_repository.dart';
import 'package:haqsathi/l10n/generated/app_localizations_en.dart';
import 'package:haqsathi/features/safety/domain/refusal_text.dart';

void main() {
  test('each new rule of the server has its own words', () {
    final text = AppLocalizationsEn();
    expect(refusalText('PT403', text), text.refusedBlocked);
    expect(refusalText('PT428', text), text.refusedTerms);
    expect(refusalText('PT429', text), text.refusedLimit);
    expect(refusalText('42501', text), isNull);
    expect(refusalText(null, text), isNull);
  });

  test('a refused request keeps the reason', () {
    expect(requestRefusal('PT403'), RequestRefusal.blocked);
    expect(requestRefusal('PT428'), RequestRefusal.terms);
    expect(requestRefusal('PT429'), RequestRefusal.tooMany);
    expect(requestRefusal('PT409'), RequestRefusal.alreadyOpen);
    expect(requestRefusal('PT422'), RequestRefusal.needsName);
    expect(requestRefusal('22023'), RequestRefusal.other);
  });
}
