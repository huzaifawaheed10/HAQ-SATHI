import 'package:haqsathi/core/platform/share_file.dart';
import 'package:haqsathi/features/discovery/data/request_follow_up_repository.dart';
import 'package:haqsathi/features/profile/data/citizen_history_repository.dart';

/// The requests and cases of one citizen.
final class FakeHistory implements CitizenHistoryRepository {
  FakeHistory([this.requests = const [], this.cases = const []]);
  List<SentRequest> requests;
  List<SharedCase> cases;

  /// What loading them answers, when it fails.
  Object? error;
  int loads = 0;

  @override
  Future<CitizenHistory> load(String owner) async {
    loads++;
    if (error case final error?) throw error;
    return CitizenHistory(requests, cases);
  }

  @override
  Never noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

/// Cancels and rates without a server.
final class FakeFollowUp implements RequestFollowUpRepository {
  bool open = false;
  Object? cancelError;
  final cancelled = <String>[];
  RatingProblem? ratingProblem;
  final ratings = <(String request, int stars)>[];

  @override
  Future<bool> hasOpenRequest(String owner, String lawyer) async => open;

  @override
  Future<void> cancel(String owner, String requestId) async {
    if (cancelError case final error?) throw error;
    cancelled.add(requestId);
  }

  @override
  Future<void> rate(String owner, String requestId, int stars) async {
    ratings.add((requestId, stars));
    if (ratingProblem case final problem?) throw RatingFailure(problem);
  }
}

/// Stands for the phone's choice of a file and its share sheet.
final class FakeShareSheet implements ShareSheet {
  bool unavailable = false;
  final titles = <String>[];

  @override
  Future<bool> shareFile(String title) async {
    titles.add(title);
    if (unavailable) throw const ShareUnavailable();
    return true;
  }
}
