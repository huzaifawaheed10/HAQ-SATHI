/// The states of a consultation request, by the server's names.
enum RequestStatus { sent, accepted, declined, cancelled }

/// The figures on Admin Overview. Counts only: no names and no case details.
final class AdminOverviewCounts {
  const AdminOverviewCounts({
    required this.openReports,
    required this.verifiedLawyers,
    required this.lawyersByCity,
    required this.requestsByStatus,
    required this.questionsAsked,
    required this.questionsThisWeek,
  });

  final int openReports;
  final int verifiedLawyers;

  /// The city with the most lawyers first. A null city stands for the
  /// lawyers who gave none.
  final List<({String? city, int lawyers})> lawyersByCity;
  final Map<RequestStatus, int> requestsByStatus;
  final int questionsAsked;

  /// Since Monday.
  final int questionsThisWeek;
}

/// An article, and how often a question led to it in the last 30 days.
typedef ArticleSearches = ({String article, int searches});

abstract interface class AdminOverviewRepository {
  Future<AdminOverviewCounts> counts(String adminId);

  /// The articles that were searched most, the first one most often.
  Future<List<ArticleSearches>> searchedArticles(String adminId);
}

/// Checks the answer of admin_get_searched_articles, as [parseOverviewCounts]
/// does with its own.
List<ArticleSearches> parseSearchedArticles(Object? rows) => [
  for (final row
      in rows is List<Object?>
          ? rows
          : throw const FormatException('Invalid article searches'))
    switch (row) {
      {'article_no': final String article, 'searches': final int searches} => (
        article: article,
        searches: searches,
      ),
      _ => throw const FormatException('Invalid article searches'),
    },
];

/// Checks the answer of admin_get_overview_counts. One bad value fails all of
/// it, so the screen never shows a wrong or invented figure.
AdminOverviewCounts parseOverviewCounts(Object? rows) {
  if (rows case [
    {
      'open_reports': final int openReports,
      'verified_lawyers': final int verifiedLawyers,
      'verified_lawyers_by_city': final List<Object?> cities,
      'requests_by_status': final Map<String, Object?> requests,
      'questions_asked': final int questionsAsked,
      'questions_this_week': final int questionsThisWeek,
    },
  ]) {
    return AdminOverviewCounts(
      openReports: openReports,
      verifiedLawyers: verifiedLawyers,
      questionsAsked: questionsAsked,
      questionsThisWeek: questionsThisWeek,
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
