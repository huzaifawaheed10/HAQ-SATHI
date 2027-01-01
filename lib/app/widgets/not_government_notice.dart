import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/haq_icons.dart';
import '../../l10n/generated/app_localizations.dart';
import 'haq_parts.dart';
import 'open_page.dart';

/// The official text of the Constitution, the same file as the app's source
/// (content/sources).
final officialConstitution = Uri.parse(
  'https://www.pakp.gov.pk/wp-content/uploads/2024/07/CoP27thA.pdf',
);

/// Where the helpline numbers come from (README.md, Sources).
final _helplineSources = [
  (
    'Ministry of Human Rights',
    'وزارت انسانی حقوق',
    Uri.parse(
      'https://www.mohr.gov.pk/Detail/YWRiYjU0NzktMGE2Zi00NDYyLTljNzktMTA2N2M2MjBlZWZl',
    ),
  ),
  (
    'Islamabad Police',
    'اسلام آباد پولیس',
    Uri.parse(
      'https://www.islamabadpolice.gov.pk/initiatives/-mergency-elplines',
    ),
  ),
  (
    'Punjab Commission on the Status of Women',
    'پنجاب کمیشن برائے حیثیتِ خواتین',
    Uri.parse('https://pcsw.punjab.gov.pk/important_helplines'),
  ),
];

/// Says that HaqSathi is not the government, and where its facts come from.
class NotGovernmentNotice extends ConsumerWidget {
  const NotGovernmentNotice({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = AppLocalizations.of(context);
    final ur = Localizations.localeOf(context).languageCode == 'ur';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(text.notGovernment),
        const SizedBox(height: 4),
        HaqLinkRow(
          icon: HaqIcons.document,
          label: text.officialConstitution,
          onTap: () => openPage(context, ref, officialConstitution),
        ),
        HaqLinkRow(
          icon: HaqIcons.phone,
          label: text.helplineSources,
          onTap: () => showHaqSheet(context, text.helplineSources, [
            HaqRows([
              for (final (en, urdu, uri) in _helplineSources)
                HaqLinkRow(
                  label: ur ? urdu : en,
                  onTap: () => openPage(context, ref, uri),
                ),
            ]),
          ]),
        ),
      ],
    );
  }
}
