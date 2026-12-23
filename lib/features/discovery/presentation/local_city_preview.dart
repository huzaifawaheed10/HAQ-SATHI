import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/widgets/entry_page.dart';
import '../../../l10n/generated/app_localizations.dart';

typedef LocalCityResult = ({int id, String en, String ur, bool ambiguous});

final localCityPreviewProvider =
    Provider<Future<LocalCityResult?> Function(String)>((ref) {
      const channel = MethodChannel('haqsathi/local_city_preview');
      return (name) async {
        final raw = await channel.invokeMapMethod<String, dynamic>('find', {
          'name': name,
        });
        if (raw == null) return null;
        return (
          id: raw['id'] as int,
          en: raw['en'] as String,
          ur: raw['ur'] as String,
          ambiguous: raw['ambiguous'] as bool,
        );
      };
    });

/// A provisional local preview; it never changes directory filters or uses GPS.
class LocalCityPreview extends ConsumerStatefulWidget {
  const LocalCityPreview({super.key});
  @override
  ConsumerState<LocalCityPreview> createState() => _LocalCityPreviewState();
}

class _LocalCityPreviewState extends ConsumerState<LocalCityPreview> {
  final name = TextEditingController();
  LocalCityResult? candidate;
  bool loading = false;
  bool checked = false;
  bool selected = false;
  bool failed = false;
  int generation = 0;

  @override
  void dispose() {
    generation++;
    name.dispose();
    super.dispose();
  }

  Future<void> search() async {
    final attempt = ++generation;
    setState(() {
      loading = true;
      checked = false;
      candidate = null;
      selected = false;
      failed = false;
    });
    LocalCityResult? found;
    var lookupFailed = false;
    try {
      found = await ref.read(localCityPreviewProvider)(name.text.trim());
    } catch (_) {
      lookupFailed = true;
    }
    if (!mounted || attempt != generation) return;
    setState(() {
      candidate = found;
      checked = true;
      failed = lookupFailed;
      loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final found = candidate;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Text(
          text.localCityTitle,
          style: Theme.of(context).textTheme.titleSmall,
        ),
        Text(text.localCityNotice),
        TextField(
          controller: name,
          maxLength: 120,
          decoration: InputDecoration(
            label: FieldLabel(text.localCityInput),
            border: const OutlineInputBorder(),
          ),
          onChanged: (_) {
            generation++;
            setState(() {
              candidate = null;
              checked = false;
              failed = false;
              selected = false;
              loading = false;
            });
          },
        ),
        OutlinedButton(
          onPressed: loading ? null : search,
          child: Text(loading ? text.localCityLoading : text.localCityCheck),
        ),
        if (checked && found == null)
          Text(failed ? text.localCityError : text.localCityUnavailable),
        if (found != null && !selected) ...[
          if (found.ambiguous) Text(text.localCityAmbiguous),
          OutlinedButton(
            onPressed: () => setState(() => selected = true),
            child: Text(
              Localizations.localeOf(context).languageCode == 'ur'
                  ? found.ur
                  : found.en,
            ),
          ),
        ],
        if (selected && found != null) ...[
          Text(
            Localizations.localeOf(context).languageCode == 'ur'
                ? found.ur
                : found.en,
          ),
          Text(text.localCitySelected),
        ],
        Text(
          text.localCityAttribution,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}
