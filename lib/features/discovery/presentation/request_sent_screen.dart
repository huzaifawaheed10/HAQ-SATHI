import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/route_access.dart';
import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/entry_page.dart';
import '../../../app/widgets/feedback_states.dart';
import 'discovery_style.dart';
import 'lawyer_identity_card.dart' show StepNumber;

/// Values match the backend enum consultation_purpose. Unknown values fall back to a plain consultation.
String _purposeLabel(String? purpose, bool ur) => switch (purpose) {
  'emergency' => ur ? 'ایمرجنسی' : 'Emergency',
  'legal_issue' => ur ? 'قانونی مسئلہ' : 'Legal issue',
  _ => ur ? 'مشاورت' : 'Consultation',
};

/// S25 Request Sent. Shown after a request is accepted by the server.
/// The citizen's phone number stays hidden until they share it themselves,
/// which they can do in History once the lawyer accepts.
class RequestSentScreen extends StatelessWidget {
  const RequestSentScreen({super.key, this.lawyerName, this.purpose});

  final String? lawyerName;
  final String? purpose;

  @override
  Widget build(BuildContext context) {
    final ur = isUrduContext(context);
    final theme = Theme.of(context);
    final name = (lawyerName?.trim().isNotEmpty == true)
        ? lawyerName!.trim()
        : (ur ? 'وکیل' : 'The lawyer');

    final title = ur ? 'درخواست بھیج دی گئی' : 'Request Sent';
    return EntryPage(
      title: title,
      brandedAppBar: true,
      header: EntryScreenHeader.neutral(title: title, pill: null),
      bottomNavigationBar: const CitizenDiscoveryNavigation(),
      children: [
        EntryCard(
          child: Column(
            children: [
              Icon(
                Icons.check_circle_outline,
                size: 56,
                color: DiscoveryStyle.green(context),
              ),
              const SizedBox(height: 12),
              Text(
                ur ? 'درخواست بھیج دی گئی' : 'Request sent',
                style: theme.textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                ur
                    ? '$name اسے دیکھیں گے۔ آپ ہسٹری میں اس کی حیثیت دیکھ سکیں گے۔'
                    : '$name will review it. You will see the status in History.',
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        EntryCard(
          child: Column(
            children: [
              _SummaryRow(
                label: ur ? 'حیثیت' : 'Status',
                value: ur ? 'بھیجی گئی' : 'Sent',
              ),
              _SummaryRow(
                label: ur ? 'مقصد' : 'Purpose',
                value: _purposeLabel(purpose, ur),
              ),
              _SummaryRow(
                label: ur ? 'آپ کا فون نمبر' : 'Your phone number',
                value: ur
                    ? 'آپ کے شیئر کرنے تک پوشیدہ'
                    : 'Hidden until you share it',
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text(
          ur ? 'آگے کیا ہوگا' : 'What happens next',
          style: theme.textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        _Step(
          number: 1,
          text: ur
              ? 'وکیل درخواست کا جائزہ لیں گے۔'
              : 'The lawyer reviews your request.',
        ),
        _Step(
          number: 2,
          text: ur
              ? 'اگر وہ قبول کریں تو آپ دونوں اپنا اپنا فون نمبر شیئر کر سکتے ہیں۔'
              : 'If they accept, each of you can choose to share a phone number.',
        ),
        _Step(
          number: 3,
          text: ur
              ? 'دستاویزات ایپ سے باہر براہِ راست اپنے وکیل کو دیں۔'
              : 'Share documents directly with your lawyer, outside the app.',
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: () => context.go(citizenHistoryPath),
          child: Text(ur ? 'ہسٹری میں دیکھیں' : 'View in History'),
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: () => context.go(lawyerDirectoryPath),
          child: Text(ur ? 'وکلا پر واپس جائیں' : 'Back to lawyers'),
        ),
      ],
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      children: [
        Expanded(child: Text(label)),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
      ],
    ),
  );
}

class _Step extends StatelessWidget {
  const _Step({required this.number, required this.text});
  final int number;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        StepNumber(number),
        const SizedBox(width: 10),
        Expanded(child: Text(text)),
      ],
    ),
  );
}
