import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/cases/domain/case_progress.dart';

void main() {
  test('each stage leads to the next one, and closed to none', () {
    expect(
      [for (final stage in CaseStage.values) stage.next],
      [
        CaseStage.hearing,
        CaseStage.evidence,
        CaseStage.arguments,
        CaseStage.judgment,
        CaseStage.closed,
        null,
      ],
    );
  });

  test('a stage is read by the name the server uses', () {
    expect(CaseStage.parse('judgment'), CaseStage.judgment);
    expect(CaseStage.parse('appeal'), isNull);
    expect(CaseStage.parse(null), isNull);
  });

  test('an update has 1 to 4000 characters after trimming', () {
    expect(isValidCaseUpdate(''), isFalse);
    expect(isValidCaseUpdate(' \n '), isFalse);
    expect(isValidCaseUpdate(' a '), isTrue);
    expect(isValidCaseUpdate('ا' * caseUpdateMaxLength), isTrue);
    expect(isValidCaseUpdate('x' * (caseUpdateMaxLength + 1)), isFalse);
  });
}
