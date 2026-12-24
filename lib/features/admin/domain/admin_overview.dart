/// The states of a consultation request, by the server's names.
enum RequestStatus { sent, accepted, declined, cancelled }

/// The figures on Admin Overview. Counts only: no names and no case details.
final class AdminOverviewCounts {
  const AdminOverviewCounts({
    required this.openReports,
    required this.verifiedLawyers,
    required this.lawyersByCity,
    required this.requestsByStatus,
  });

  final int openReports;
  final int verifiedLawyers;

  /// The city with the most lawyers first. A null city stands for the
  /// lawyers who gave none.
  final List<({String? city, int lawyers})> lawyersByCity;
  final Map<RequestStatus, int> requestsByStatus;
}

/// An article, and how often it was opened in the last 30 days.
typedef ArticleOpenings = ({String article, int openings});

abstract interface class AdminOverviewRepository {
  /// Null while the server does not have the function for these figures.
  Future<AdminOverviewCounts?> counts(String adminId);

  /// The articles that were opened most, the first one most often. Null while
  /// the server does not count them.
  Future<List<ArticleOpenings>?> articleOpenings(String adminId);
}

/// Checks the answer of admin_get_article_openings, as [parseOverviewCounts]
/// does with its own.
List<ArticleOpenings> parseArticleOpenings(Object? rows) => [
  for (final row
      in rows is List<Object?>
          ? rows
          : throw const FormatException('Invalid article openings'))
    switch (row) {
      {'article_no': final String article, 'openings': final int openings} => (
        article: article,
        openings: openings,
      ),
      _ => throw const FormatException('Invalid article openings'),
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
