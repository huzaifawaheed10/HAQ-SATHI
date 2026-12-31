import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import 'entry_header.dart';
import 'haq_parts.dart';

/// Picks the approved Urdu or English copy for widgets built in this file.
bool isUrduContext(BuildContext context) =>
    Localizations.localeOf(context).languageCode == 'ur';

/// S21: an actionable empty state. Callers decide when it is shown.
class HaqEmptyState extends StatelessWidget {
  const HaqEmptyState({
    super.key,
    required this.title,
    required this.body,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String body;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final texts = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(title, style: texts.titleMedium, textAlign: TextAlign.center),
        const SizedBox(height: 6),
        Text(
          body,
          style: texts.bodyMedium!.copyWith(
            color: HaqPalette.of(context).inkSoft,
          ),
          textAlign: TextAlign.center,
        ),
        if (actionLabel != null && onAction != null) ...[
          const SizedBox(height: 18),
          FilledButton(onPressed: onAction, child: Text(actionLabel!)),
        ],
      ],
    );
  }
}

/// S22: offline notice. The caller shows it only while the device is offline.
class HaqOfflineBanner extends StatelessWidget {
  const HaqOfflineBanner({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Text(
      AppLocalizations.of(context).offlineBanner,
      style: Theme.of(context).textTheme.bodyLarge,
    ),
  );
}

/// Marks legal or safety copy that has not been reviewed by a qualified reviewer.
class HaqDraftBanner extends StatelessWidget {
  const HaqDraftBanner({super.key, this.note});

  /// Optional line shown under the draft title, such as what is not yet translated.
  final String? note;

  @override
  Widget build(BuildContext context) => HaqNote.of(
    Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: isUrduContext(context)
                ? 'مسودہ، ابھی قانونی جائزہ نہیں ہوا'
                : 'Draft, not yet legally reviewed',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          if (note case final note?) TextSpan(text: '\n$note'),
        ],
      ),
      style: HaqNote.style(context),
    ),
  );
}

/// Says what happened to an action that did not go through, next to the control
/// that sent it. A screen reader announces it when it appears. With an
/// [actionLabel] and no [onAction], the button shows as disabled.
class HaqActionNotice extends StatelessWidget {
  const HaqActionNotice({
    super.key,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Semantics(
        liveRegion: true,
        child: Text(
          message,
          style: Theme.of(context).textTheme.bodyMedium!.copyWith(
            color: HaqPalette.of(context).redText,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
      if (actionLabel case final label?) ...[
        const SizedBox(height: 8),
        HaqSmallButton(label, onPressed: onAction),
      ],
    ],
  );
}
