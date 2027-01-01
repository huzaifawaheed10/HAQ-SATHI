import 'package:material_ui/material_ui.dart';

import '../../../app/widgets/haq_dialog.dart';
import '../../../app/widgets/haq_parts.dart';

String suspensionTitle(String? name, bool ur) => name == null
    ? (ur ? 'وکیل معطل کریں؟' : 'Suspend this lawyer?')
    : (ur ? '$name کو معطل کریں؟' : 'Suspend $name?');

/// What the server does when it suspends a lawyer. [closesReport] adds what
/// happens to the report the suspension comes from.
List<String> suspensionLines(
  String? name,
  bool ur, {
  required bool closesReport,
}) => [
  if (name == null)
    ur ? 'اس وکیل نے نام نہیں دیا۔' : 'This lawyer has not given a name.',
  ur
      ? 'وکیل کو "وکیل تلاش کریں" کی فہرست سے ہٹا دیا جائے گا۔'
      : 'The lawyer is removed from Find a lawyer.',
  ur
      ? 'وکیل اپنے مقدمات نہیں کھول سکیں گے اور درخواستیں نہیں لے سکیں گے۔'
      : 'They can no longer open their cases or take requests.',
  ur
      ? 'جن درخواستوں کا جواب نہیں دیا گیا وہ منسوخ ہو جائیں گی، اور یہ ان شہریوں کی ہسٹری میں نظر آئے گا۔'
      : 'Requests they have not answered are cancelled, and those citizens see this in their History.',
  ur
      ? 'قبول شدہ درخواستیں اور شیئر کیے گئے مقدمات باقی رہیں گے۔ ان شہریوں کو بتایا جائے گا کہ وکیل دستیاب نہیں، وجہ نہیں۔'
      : 'Accepted requests and shared cases stay. Those citizens are told that the lawyer is not available, not why.',
  ur
      ? 'آپ کی وجہ وکیل کے ریکارڈ میں محفوظ ہوگی، اور وکیل کا اکاؤنٹ اسے پڑھ سکتا ہے۔'
      : 'Your reason is saved on the lawyer\'s record, and the lawyer\'s account can read it.',
  ur
      ? 'اپنی وجہ میں رپورٹ کرنے والے کا نام نہ لکھیں۔'
      : 'Do not name the person who reported in your reason.',
  if (closesReport)
    ur
        ? 'یہ رپورٹ "کارروائی ہوئی" کے طور پر بند ہو جائے گی۔'
        : 'This report is closed as "Action taken".',
  ur
      ? 'وکیل کے ساتھ فون نمبر کی شیئرنگ بند ہو جائے گی، اور بحالی کے بعد بھی بند رہے گی۔'
      : 'Phone sharing with them ends, and stays off if they come back.',
  ur
      ? 'صرف ایڈمن وکیل کو بحال کر سکتا ہے، لائسنس کے جائزے کی اسکرین پر۔'
      : 'Only an admin can reinstate the lawyer, on the licence review screen.',
];

/// Asks before an administrator's action. Pops true when it is confirmed.
class ConfirmActionDialog extends StatelessWidget {
  const ConfirmActionDialog({
    super.key,
    required this.title,
    required this.lines,
    required this.confirm,
    required this.ur,
    this.suspends = false,
  });
  final String title;
  final List<String> lines;
  final String confirm;
  final bool ur;

  /// A suspension is confirmed with the red button, after a list of what it
  /// does.
  final bool suspends;

  @override
  Widget build(BuildContext context) => HaqDialog(
    title: Text(title),
    content: suspends
        ? HaqBullets(lines)
        : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            spacing: 8,
            children: [for (final line in lines) Text(line)],
          ),
    actions: [
      OutlinedButton(
        onPressed: () => Navigator.pop(context, false),
        child: Text(ur ? 'منسوخ' : 'Cancel'),
      ),
      FilledButton(
        style: suspends
            ? haqKey(context, kind: KeyKind.danger, size: KeySize.medium)
            : null,
        onPressed: () => Navigator.pop(context, true),
        child: Text(confirm),
      ),
    ],
  );
}
