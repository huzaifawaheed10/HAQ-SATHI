import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/route_access.dart';
import '../../../app/widgets/citizen_navigation.dart';
import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/entry_page.dart';
import '../../../app/widgets/feedback_states.dart';
import '../../../app/widgets/haq_parts.dart';
import '../../../l10n/generated/app_localizations.dart';
import 'lawyer_identity_card.dart' show NextStepsCard;

/// Values match the backend enum consultation_purpose. Unknown values fall back to a plain consultation.
String _purposeLabel(String? purpose, bool ur) => switch (purpose) {
  'emergency' => ur ? 'ایمرجنسی' : 'Emergency',
  'legal_issue' => ur ? 'قانونی مسئلہ' : 'Legal issue',
  _ => ur ? 'مشاورت' : 'Consultation',
};

/// S25 Request Sent. Shown after the server has the request.
class RequestSentScreen extends StatelessWidget {
  const RequestSentScreen({
    super.key,
    this.lawyerName,
    this.purpose,
    this.sharesPhone = false,
  });

  final String? lawyerName;
  final String? purpose;

  /// The citizen chose to share the number once the lawyer accepts. Without
  /// that it stays hidden until they share it in History.
  final bool sharesPhone;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final texts = Theme.of(context).textTheme;
    final p = HaqPalette.of(context);
    final name = lawyerName?.trim() ?? '';
    return EntryPage(
      title: text.sentTitle,
      chip: HaqChip(text.sentChip),
      bottomNavigationBar: const CitizenNavigation(),
      gap: 12,
      children: [
        const SizedBox(height: 8),
        Center(
          child: Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(color: p.mint, shape: BoxShape.circle),
            child: Icon(Icons.check_rounded, size: 32, color: p.green),
          ),
        ),
        Column(
          children: [
            Text(
              text.sentHeading,
              textAlign: TextAlign.center,
              style: texts.titleMedium!.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(
              text.sentText(name.isEmpty ? text.sentSomebody : name),
              textAlign: TextAlign.center,
              style: texts.bodySmall!.copyWith(color: p.mute),
            ),
          ],
        ),
        EntryCard(
          child: Column(
            spacing: 6,
            children: [
              for (final (label, value) in [
                (text.sentStatus, text.sentChip),
                (
                  text.requestPurpose,
                  _purposeLabel(purpose, isUrduContext(context)),
                ),
                (
                  text.requestPhone,
                  sharesPhone ? text.sentPhoneAccepted : text.sentPhoneLater,
                ),
              ])
                HaqFact(label, value),
            ],
          ),
        ),
        FilledButton(
          onPressed: () => context.go(citizenHistoryPath),
          child: Text(text.sentHistory),
        ),
        OutlinedButton(
          onPressed: () => context.go(lawyerDirectoryPath),
          child: Text(text.sentBack),
        ),
        NextStepsCard([text.stepReviews, text.stepCalls, text.stepDocuments]),
      ],
    );
  }
}
