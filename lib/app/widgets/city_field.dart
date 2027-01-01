import 'package:material_ui/material_ui.dart';

import '../../core/places/cities.dart';
import 'feedback_states.dart';
import 'haq_parts.dart';

/// Chooses a city from the list, or lets people type one that is not in it.
/// [controller] holds what is stored: the English name of a city of the list,
/// the typed name of any other one, and nothing while none is chosen.
class CityField extends StatefulWidget {
  const CityField({
    super.key,
    required this.controller,
    this.label,
    this.enabled = true,
    this.maxLength,
    this.validator,
    this.missing,
    this.onChanged,
    this.onChosen,
  });

  final TextEditingController controller;

  /// Null where the page says it.
  final String? label;
  final bool enabled;
  final int? maxLength;

  /// Checks a typed city.
  final FormFieldValidator<String>? validator;

  /// What the list says while no city is chosen, where one has to be.
  final String? missing;
  final VoidCallback? onChanged;

  /// A city of the list was chosen, not one that is still being typed.
  final VoidCallback? onChosen;

  @override
  State<CityField> createState() => _CityFieldState();
}

class _CityFieldState extends State<CityField> {
  static const _none = '';

  /// No city has this name.
  static const _other = '*';

  late bool _typing;

  String get _stored => widget.controller.text.trim();

  @override
  void initState() {
    super.initState();
    _typing = _stored.isNotEmpty && cityNamed(_stored) == null;
    widget.controller.addListener(_changedOutside);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_changedOutside);
    super.dispose();
  }

  /// The filters are cleared, or a profile is shown again after a save.
  void _changedOutside() {
    if (mounted) setState(() {});
  }

  void _choose(String? value) {
    setState(() {
      _typing = value == _other;
      widget.controller.text = _typing ? '' : value ?? _none;
    });
    widget.onChanged?.call();
    if (cityNamed(value) != null) widget.onChosen?.call();
  }

  @override
  Widget build(BuildContext context) {
    final ur = isUrduContext(context);
    final value = _typing ? _other : cityNamed(_stored)?.en ?? _none;
    Widget labeled(String? label, Widget field) =>
        label == null ? field : LabeledField(label: label, child: field);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        labeled(
          widget.label,
          HaqDropdown<String>(
            // The form field keeps its first value; a new one needs a new field.
            fieldKey: ValueKey(value),
            value: value,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            validator: (value) => value == _none ? widget.missing : null,
            items: [
              (_none, ur ? 'کوئی شہر نہیں' : 'No city'),
              for (final city in cities) (city.en, ur ? city.ur : city.en),
              (_other, ur ? 'دوسرا شہر' : 'Other city'),
            ],
            onChanged: widget.enabled ? _choose : null,
          ),
        ),
        if (_typing) ...[
          const SizedBox(height: 12),
          LabeledField(
            label: ur ? 'شہر کا نام' : 'City name',
            child: TextFormField(
              controller: widget.controller,
              enabled: widget.enabled,
              maxLength: widget.maxLength,
              minLines: 1,
              maxLines: longestTyped,
              keyboardType: TextInputType.text,
              inputFormatters: [noLineBreak],
              autocorrect: false,
              enableSuggestions: false,
              enableIMEPersonalizedLearning: false,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              validator: widget.validator,
              onChanged: (_) => widget.onChanged?.call(),
              decoration: const InputDecoration(errorMaxLines: 8),
            ),
          ),
        ],
      ],
    );
  }
}
