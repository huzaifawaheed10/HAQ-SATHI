import '../../auth/domain/session.dart';
import '../../rights/domain/legal_content.dart';

final class AdminOverview {
  const AdminOverview({
    required this.lawyersByStatus,
    required this.openReports,
    required this.requestsByStatus,
    required this.savedQuestions,
    required this.questionsThisWeek,
    required this.lawyersByCity,
    required this.topArticles,
  });

  final Map<String, int> lawyersByStatus;
  final int openReports;
  final Map<String, int> requestsByStatus;
  final int savedQuestions;
  final int questionsThisWeek;
  final Map<String, int> lawyersByCity;
  final Map<String, int> topArticles;
}

final class ApplicationSummary {
  const ApplicationSummary({
    required this.userId,
    required this.name,
    required this.city,
    required this.license,
    required this.barCouncil,
    required this.status,
    required this.submittedAt,
  });

  final String userId;
  final String name;
  final String city;
  final String license;
  final String barCouncil;
  final LawyerStatus status;
  final DateTime submittedAt;
}

final class ApplicationDetail {
  const ApplicationDetail({
    required this.summary,
    required this.experienceYears,
    required this.areas,
    required this.courts,
    required this.languages,
    required this.priorClosures,
    this.bio,
    this.education,
    this.officeAddress,
    this.caseHighlights,
    this.rejectionReason,
    this.suspensionReason,
  });

  final ApplicationSummary summary;
  final int experienceYears;
  final List<String> areas;
  final List<String> courts;
  final List<String> languages;

  /// Earlier accounts that used this license and were deleted.
  final List<PriorClosure> priorClosures;
  final String? bio;
  final String? education;
  final String? officeAddress;
  final String? caseHighlights;
  final String? rejectionReason;
  final String? suspensionReason;
}

typedef PriorClosure = ({DateTime closedAt, bool wasSuspended, int reports});

enum ReportStatus {
  open('open'),
  dismissed('dismissed'),
  actionTaken('action_taken');

  const ReportStatus(this.wire);

  final String wire;
}

final class LawyerReport {
  const LawyerReport({
    required this.id,
    required this.lawyerName,
    required this.reportCount,
    required this.reason,
    required this.status,
    required this.createdAt,
    this.details,
    this.resolution,
  });

  final String id;
  final String lawyerName;
  final int reportCount;
  final String reason;
  final ReportStatus status;
  final DateTime createdAt;
  final String? details;
  final String? resolution;
}

typedef AuditEvent = ({
  String action,
  String targetType,
  String targetId,
  DateTime occurredAt,
  String? reason,
});

enum ContentStatus { draft, reviewed, published, withdrawn }

/// Every stored version of one article, newest first.
final class ArticleVersion {
  const ArticleVersion({required this.article, required this.status});

  final Article article;
  final ContentStatus status;
}

final class GuideVersion {
  const GuideVersion({
    required this.version,
    required this.status,
    required this.english,
    required this.urdu,
    this.reviewer,
  });

  final int version;
  final ContentStatus status;
  final List<GuideSection> english;
  final List<GuideSection> urdu;
  final String? reviewer;
}

final class HelplineRecord {
  const HelplineRecord({
    required this.nameEn,
    required this.nameUr,
    required this.phone,
    required this.jurisdiction,
    required this.sourceUrl,
    required this.verified,
    required this.active,
    this.id,
  });

  final String? id;
  final String nameEn;
  final String nameUr;
  final String phone;
  final String jurisdiction;
  final String sourceUrl;
  final bool verified;
  final bool active;
}

/// Plain-text form of a guide: `# Heading` lines, then one item per line.
String guideToText(List<GuideSection> sections) => [
  for (final section in sections) ...['# ${section.title}', ...section.items],
].join('\n');

/// Null when the text has no heading, or a heading without items.
List<GuideSection>? guideFromText(String text) {
  final sections = <GuideSection>[];
  for (final raw in text.split('\n')) {
    final line = raw.trim();
    if (line.isEmpty) continue;
    if (line.startsWith('#')) {
      final title = line.replaceFirst(RegExp(r'^#+\s*'), '');
      if (title.isEmpty) return null;
      sections.add(GuideSection(title: title, items: []));
    } else if (sections.isEmpty) {
      return null;
    } else {
      sections.last.items.add(line);
    }
  }
  return sections.isEmpty || sections.any((section) => section.items.isEmpty)
      ? null
      : sections;
}

abstract interface class AdminRepository {
  Future<AdminOverview> overview();
  Future<List<ApplicationSummary>> applications(LawyerStatus status);
  Future<ApplicationDetail> application(String userId);

  /// The server refuses a [license] that differs from the submitted one.
  Future<void> approve(String userId, String license);
  Future<void> reject(String userId, String reason);
  Future<void> suspend(String userId, String reason);
  Future<void> reinstate(String userId, String reason, {required bool list});

  Future<List<LawyerReport>> reports(ReportStatus status);
  Future<void> resolveReport(String id, String reason, {required bool suspend});
  Future<List<AuditEvent>> audit();

  Future<List<ArticleVersion>> articles();
  Future<void> reviseArticle(
    Article base, {
    required String summaryEn,
    required String summaryUr,
    required List<String> keywordsEn,
    required List<String> keywordsUr,
  });
  Future<void> publishArticle(Article article, String reviewer, DateTime day);
  Future<void> withdrawArticle(String number, String reason);

  Future<List<GuideVersion>> guides();
  Future<void> saveGuide(List<GuideSection> english, List<GuideSection> urdu);
  Future<void> publishGuide(int version, String reviewer, DateTime day);

  Future<List<HelplineRecord>> helplines();
  Future<void> saveHelpline(HelplineRecord helpline);
}
