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
      head: const PageHead(
        scene: HeadScene.khyber,
        sheetAt: 262,
        object: HeadObject.centered('envelope', size: 218, top: 81.8),
      ),
      chip: HaqChip(text.sentChip),
      bottomNavigationBar: const CitizenNavigation(),
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Column(
            children: [
              Text(
                text.sentHeading,
                textAlign: TextAlign.center,
                style: texts.titleMedium,
              ),
              const SizedBox(height: 6),
              Text(
                text.sentText(name.isEmpty ? text.sentSomebody : name),
                textAlign: TextAlign.center,
                style: texts.bodyMedium!.copyWith(color: p.inkSoft),
              ),
            ],
          ),
        ),
        HaqRows(closed: true, [
          HaqFact(text.sentStatus, text.sentChip),
          HaqFact(
            text.requestPurpose,
            _purposeLabel(purpose, isUrduContext(context)),
          ),
          HaqFact(
            text.requestPhone,
            sharesPhone ? text.sentPhoneAccepted : text.sentPhoneLater,
          ),
        ]),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 15,
          children: [
            FilledButton(
              style: haqKey(context, kind: KeyKind.main, size: KeySize.large),
              onPressed: () => context.go(citizenHistoryPath),
              child: Text(text.sentHistory, textAlign: TextAlign.center),
            ),
            OutlinedButton(
              onPressed: () => context.go(lawyerDirectoryPath),
              child: Text(text.sentBack, textAlign: TextAlign.center),
            ),
          ],
        ),
        NextStepsCard([text.stepReviews, text.stepCalls, text.stepDocuments]),
      ],
    );
  }
}
