import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/platform/external_app.dart';
import '../../l10n/generated/app_localizations.dart';
import 'entry_page.dart';

/// The official text of the Constitution, the same file as the app's source
/// (content/sources).
final officialConstitution = Uri.parse(
  'https://www.pakp.gov.pk/wp-content/uploads/2024/07/CoP27thA.pdf',
);

/// Where the helpline numbers come from (docs/review/helplines.md).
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

  Future<void> _open(BuildContext context, WidgetRef ref, Uri uri) async {
    final messenger = ScaffoldMessenger.of(context);
    var opened = false;
    try {
      opened = await ref.read(externalAppProvider)(uri);
    } catch (_) {}
    // The address can then be typed into a browser.
    if (!opened) {
      messenger.showSnackBar(SnackBar(content: Text(uri.toString())));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = AppLocalizations.of(context);
    final ur = Localizations.localeOf(context).languageCode == 'ur';
    return EntryCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(text.notGovernment),
          Wrap(
            spacing: 8,
            children: [
              TextButton(
                onPressed: () => _open(context, ref, officialConstitution),
                child: Text(text.officialConstitution),
              ),
              TextButton(
                onPressed: () => showModalBottomSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  builder: (_) => SafeArea(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            text.helplineSources,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          for (final (en, urdu, uri) in _helplineSources)
                            TextButton(
                              onPressed: () => _open(context, ref, uri),
                              child: Text(ur ? urdu : en),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
                child: Text(text.helplineSources),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
