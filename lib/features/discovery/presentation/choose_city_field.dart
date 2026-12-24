import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/widgets/city_field.dart';
import '../../../app/widgets/feedback_states.dart';
import '../../../core/places/cities.dart';
import '../../../core/text/bidi_isolate.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../profile/domain/citizen_profile.dart';
import '../../profile/presentation/citizen_profile_controller.dart';

/// Asks a citizen who has no city for one and saves it in their profile, which
/// puts the lawyers of that city first. Then it says where the city is kept.
class ChooseCityField extends ConsumerStatefulWidget {
  const ChooseCityField({super.key});

  @override
  ConsumerState<ChooseCityField> createState() => _ChooseCityFieldState();
}

class _ChooseCityFieldState extends ConsumerState<ChooseCityField> {
  final _city = TextEditingController();

  /// Whether the city in the field was sent from here.
  bool _sent = false;

  @override
  void dispose() {
    _city.dispose();
    super.dispose();
  }

  void _save() {
    FocusScope.of(context).unfocus();
    setState(() => _sent = true);
    ref.read(citizenProfileControllerProvider.notifier).saveCity(_city.text);
  }

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final ur = isUrduContext(context);
    final state = ref.watch(citizenProfileControllerProvider);
    final city = state is ProfileReady ? state.profile.city?.trim() ?? '' : '';
    final List<Widget> children;
    if (state is ProfileReady && city.isEmpty) {
      final saving = state.save == ProfileSave.saving;
      final failed = _sent && state.retryDetails;
      children = [
        CityField(
          controller: _city,
          label: ur ? 'اپنا شہر منتخب کریں' : 'Choose your city',
          enabled: !saving,
          maxLength: 120,
          validator: (value) =>
              CitizenProfile.validText(value) ? null : text.profileTextError,
          onChanged: () => setState(() => _sent = false),
          onChosen: _save,
        ),
        const SizedBox(height: 4),
        if (saving)
          const LinearProgressIndicator()
        else
          _message(
            failed
                ? text.profileDetailsFailure
                : ur
                ? 'آپ جو شہر منتخب کریں گے وہ آپ کے پروفائل میں محفوظ ہو جائے گا۔'
                : 'The city you choose will be saved in your profile.',
            failed: failed,
          ),
        if (!saving && _city.text.trim().isNotEmpty) ...[
          const SizedBox(height: 8),
          FilledButton.tonal(
            onPressed: CitizenProfile.validText(_city.text) ? _save : null,
            child: Text(ur ? 'شہر محفوظ کریں' : 'Save city'),
          ),
        ],
      ];
    } else if (_sent && state is ProfileReady) {
      final name = isolated(cityLabel(city, urdu: ur));
      children = [
        _message(
          ur
              ? '$name آپ کے پروفائل میں محفوظ ہو گیا ہے۔ آپ اسے "میرا پروفائل" میں بدل سکتے ہیں۔'
              : '$name is saved in your profile. You can change it on My Profile.',
        ),
      ];
    } else if (_sent && state is ProfileUnavailable) {
      children = [_message(text.profileAccessFailure, failed: true)];
    } else {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }

  Widget _message(String message, {bool failed = false}) {
    final theme = Theme.of(context);
    return Semantics(
      liveRegion: _sent,
      child: Text(
        message,
        style: failed
            ? theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              )
            : theme.textTheme.bodySmall,
      ),
    );
  }
}
