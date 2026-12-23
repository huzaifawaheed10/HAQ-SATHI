/// The states of a consultation request, by the server's names.
enum RequestStatus { sent, accepted, declined, cancelled }

/// The figures on Admin Overview. Counts only: no names and no case details.
final class AdminOverviewCounts {
  const AdminOverviewCounts({
    required this.openReports,
    required this.verifiedLawyers,
    required this.lawyersByCity,
    required this.questionsAsked,
    required this.questionsThisWeek,
    required this.requestsByStatus,
  });

  final int openReports;
  final int verifiedLawyers;

  /// The city with the most lawyers first. A null city stands for the
  /// lawyers who gave none.
  final List<({String? city, int lawyers})> lawyersByCity;
  final int questionsAsked;
  final int questionsThisWeek;
  final Map<RequestStatus, int> requestsByStatus;
}

abstract interface class AdminOverviewRepository {
  /// Null while the server does not have the function for these figures.
  Future<AdminOverviewCounts?> counts(String adminId);
}

/// Checks the answer of admin_get_overview_counts. One bad value fails all of
/// it, so the screen never shows a wrong or invented figure.
AdminOverviewCounts parseOverviewCounts(Object? rows) {
  if (rows case [
    {
      'open_reports': final int openReports,
      'verified_lawyers': final int verifiedLawyers,
      'verified_lawyers_by_city': final List<Object?> cities,
      'questions_asked': final int questionsAsked,
      'questions_this_week': final int questionsThisWeek,
      'requests_by_status': final Map<String, Object?> requests,
    },
  ]) {
    return AdminOverviewCounts(
      openReports: openReports,
      verifiedLawyers: verifiedLawyers,
      lawyersByCity: [
        for (final row in cities)
          switch (row) {
            {'city': final String? city, 'lawyers': final int lawyers} => (
              city: city,
              lawyers: lawyers,
            ),
            _ => throw const FormatException('Invalid overview figures'),
          },
      ],
      questionsAsked: questionsAsked,
      questionsThisWeek: questionsThisWeek,
      requestsByStatus: {
        for (final status in RequestStatus.values)
          status: switch (requests[status.name]) {
            final int count => count,
            _ => throw const FormatException('Invalid overview figures'),
          },
      },
    );
  }
  throw const FormatException('Invalid overview figures');
}
