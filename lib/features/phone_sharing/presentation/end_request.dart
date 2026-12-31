import 'package:material_ui/material_ui.dart';

import '../../../app/widgets/haq_dialog.dart';

String endRequestLabel(bool ur) => ur ? 'درخواست ختم کریں' : 'End request';

/// Asks before an accepted request ends. [what] says what that changes.
Future<bool> confirmEndRequest(
  BuildContext context, {
  required String what,
}) async {
  final ur = Localizations.localeOf(context).languageCode == 'ur';
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialog) => HaqDialog(
      title: Text(ur ? 'یہ درخواست ختم کریں؟' : 'End this request?'),
      content: Text(what),
      actions: [
        OutlinedButton(
          onPressed: () => Navigator.pop(dialog, false),
          child: Text(MaterialLocalizations.of(dialog).cancelButtonLabel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(dialog, true),
          child: Text(endRequestLabel(ur)),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}
