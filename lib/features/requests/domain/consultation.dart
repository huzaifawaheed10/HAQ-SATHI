enum ConsultationPurpose {
  emergency('emergency'),
  legalIssue('legal_issue'),
  consultation('consultation');

  const ConsultationPurpose(this.wire);

  final String wire;
}

enum ConsultationStatus { sent, accepted, declined, cancelled }

final class Consultation {
  const Consultation({
    required this.id,
    required this.iAmLawyer,
    required this.counterpartId,
    required this.counterpartName,
    required this.purpose,
    required this.description,
    required this.articleNumbers,
    required this.status,
    required this.myPhoneShared,
    required this.counterpartPhoneShared,
    required this.createdAt,
  });

  final String id;
  final bool iAmLawyer;
  final String counterpartId;
  final String counterpartName;
  final ConsultationPurpose purpose;
  final String description;
  final List<String> articleNumbers;
  final ConsultationStatus status;
  final bool myPhoneShared;
  final bool counterpartPhoneShared;
  final DateTime createdAt;
}

final class NewConsultation {
  const NewConsultation({
    required this.lawyerId,
    required this.purpose,
    required this.description,
    required this.sharePhone,
    required this.articleNumbers,
    required this.idempotencyKey,
  });

  final String lawyerId;
  final ConsultationPurpose purpose;
  final String description;
  final bool sharePhone;
  final List<String> articleNumbers;

  /// The same key is sent on a retry, so a request is never created twice.
  final String idempotencyKey;
}

abstract interface class ConsultationRepository {
  Future<List<Consultation>> mine();
  Future<void> submit(NewConsultation request);
  Future<void> decide(
    String id, {
    required bool accept,
    required bool sharePhone,
  });
  Future<void> withdrawPhone(String id);

  /// Null when the other person does not currently share a number.
  Future<String?> counterpartPhone(String id);
}
