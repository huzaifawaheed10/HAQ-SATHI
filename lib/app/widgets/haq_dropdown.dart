import 'package:material_ui/material_ui.dart';

import '../../core/theme/haq_icons.dart';

/// A field that opens a list to choose from. A long name takes more lines, in
/// the field and in the list.
class HaqDropdown<T> extends StatelessWidget {
  const HaqDropdown({
    super.key,
    this.fieldKey,
    required this.value,
    required this.items,
    required this.onChanged,
    this.hint,
    this.errorText,
    this.validator,
    this.autovalidateMode,
  });

  /// A new one lets the field forget what was chosen in it.
  final Key? fieldKey;
  final T? value;
  final List<(T, String)> items;

  /// Null while nothing can be chosen.
  final ValueChanged<T?>? onChanged;
  final String? hint;
  final String? errorText;
  final FormFieldValidator<T>? validator;
  final AutovalidateMode? autovalidateMode;

  /// A field with one line is as high as one to type in.
  static const _room = EdgeInsets.symmetric(vertical: 12);

  @override
  Widget build(BuildContext context) => DropdownButtonFormField<T>(
    key: fieldKey,
    initialValue: value,
    isExpanded: true,
    isDense: false,
    menuMaxHeight: 400,
    style: Theme.of(context).textTheme.bodyLarge,
    icon: const Icon(HaqIcons.down, size: 20),
    hint: switch (hint) {
      final hint? => Padding(padding: _room, child: Text(hint)),
      null => null,
    },
    decoration: InputDecoration(
      contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 1),
      errorText: errorText,
      errorMaxLines: 8,
    ),
    autovalidateMode: autovalidateMode,
    validator: validator,
    items: [
      for (final (value, label) in items)
        DropdownMenuItem(
          value: value,
          child: Padding(
            padding: _room,
            child: Text(label, maxLines: 4, overflow: TextOverflow.ellipsis),
          ),
        ),
    ],
    onChanged: onChanged,
  );
}
