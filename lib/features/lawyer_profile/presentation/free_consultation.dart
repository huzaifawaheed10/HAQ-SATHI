import 'package:material_ui/material_ui.dart';

import '../../../app/widgets/haq_dialog.dart';

/// What a fee of 0 reads as, instead of "Rs 0".
String freeConsultationLabel(bool ur) =>
    ur ? 'مفت مشاورت' : 'Free consultation';

/// Asks before a fee of 0 goes to the server.
Future<bool> confirmFreeConsultation(BuildContext context) async {
  final ur = Localizations.localeOf(context).languageCode == 'ur';
  String t(String en, String urdu) => ur ? urdu : en;
  return await showDialog<bool>(
        context: context,
        builder: (dialog) => HaqDialog(
          title: Text(t('Offer free consultations?', 'مفت مشاورت دیں گے؟')),
          content: Text(
            t(
              'Your fee is 0, so citizens see "Free consultation".',
              'آپ کی فیس 0 ہے، اس لیے شہریوں کو "مفت مشاورت" نظر آئے گا۔',
            ),
          ),
          actions: [
            OutlinedButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: Text(t('Go back', 'واپس جائیں')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: Text(t('Yes, free', 'ہاں، مفت')),
            ),
          ],
        ),
      ) ??
      false;
}
