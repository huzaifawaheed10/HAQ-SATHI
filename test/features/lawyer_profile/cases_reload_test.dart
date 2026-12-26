import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/lawyer_profile/data/lawyer_work_repository.dart';

import '../../support/app_harness.dart';
import '../../support/design_frames.dart';

class _Work implements LawyerWorkRepository {
  List<LawyerWorkItem> cases = const [];

  @override
  Future<List<LawyerWorkItem>> load(
    String owner, {
    required bool cases,
  }) async => cases ? this.cases : const [];

  @override
  Never noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

void main() {
  // Requests keeps the cases for its hearing line. Without a new load, Cases
  // would show them as they were when Requests opened.
  testWidgets('Cases shows what changed while Requests was open', (
    tester,
  ) async {
    final work = _Work();
    final app = await pumpApp(
      tester,
      account: verifiedLawyer,
      overrides: [lawyerWorkRepositoryProvider.overrideWithValue(work)],
    );
    work.cases = const [
      LawyerWorkItem(
        id: 'c1',
        title: 'Added on another phone',
        status: 'filed',
      ),
    ];
    await app.tapText('Cases');
    expect(find.textContaining('Added on another phone'), findsWidgets);
  });
}
