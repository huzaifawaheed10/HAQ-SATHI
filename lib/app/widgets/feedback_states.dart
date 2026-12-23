import 'package:material_ui/material_ui.dart';

/// Picks the approved Urdu or English copy for widgets built in this file.
bool isUrduContext(BuildContext context) =>
    Localizations.localeOf(context).languageCode == 'ur';

/// S21: an actionable empty state. Callers decide when it is shown.
class HaqEmptyState extends StatelessWidget {
  const HaqEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String body;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        children: [
          Icon(icon, size: 40, color: theme.colorScheme.primary),
          const SizedBox(height: 12),
          Text(
            title,
            style: theme.textTheme.titleMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(body, textAlign: TextAlign.center),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 12),
            FilledButton(onPressed: onAction, child: Text(actionLabel!)),
          ],
        ],
      ),
    );
  }
}

/// S22: offline notice. The caller shows it only while the device is offline;
/// the default copy is used when no message is passed.
class HaqOfflineBanner extends StatelessWidget {
  const HaqOfflineBanner({super.key, this.message});

  final String? message;

  /// The notice is cream in both themes, so its letters are dark in both.
  static const _ink = Color(0xFF8A5A00);

  @override
  Widget build(BuildContext context) {
    final ur = isUrduContext(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF8E1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE0B040)),
      ),
      child: Row(
        children: [
          const Icon(Icons.cloud_off_outlined, color: _ink),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message ??
                  (ur
                      ? 'آپ آف لائن ہیں۔ وکیل تلاش کرنے کے لیے انٹرنیٹ چاہیے۔'
                      : 'You are offline. Lawyer search needs internet.'),
              style: const TextStyle(color: _ink),
            ),
          ),
        ],
      ),
    );
  }
}

/// S24: location is off. Opening system settings is passed in by the caller;
/// when it is null the button is disabled and the limitation is stated.
class HaqLocationOffCard extends StatelessWidget {
  const HaqLocationOffCard({
    super.key,
    this.onOpenSettings,
    this.onContinueWithCity,
  });

  final VoidCallback? onOpenSettings;
  final VoidCallback? onContinueWithCity;

  @override
  Widget build(BuildContext context) {
    final ur = isUrduContext(context);
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        children: [
          Icon(
            Icons.location_off_outlined,
            size: 40,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(height: 12),
          Text(
            ur ? 'لوکیشن بند ہے' : 'Location is off',
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 6),
          Text(
            ur
                ? 'وکلا دیکھنے کے لیے شہر منتخب کریں۔ اس ورژن میں لوکیشن استعمال نہیں ہوتی، اور آپ کی لوکیشن کبھی محفوظ نہیں ہوتی۔'
                : 'Choose a city to see lawyers. Location is not used in this version, and your location is never saved.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: onOpenSettings,
            child: Text(ur ? 'لوکیشن آن کریں' : 'Turn on location'),
          ),
          if (onOpenSettings == null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                ur
                    ? 'ابھی منسلک نہیں ہے'
                    : 'Opening settings is not connected yet.',
                style: theme.textTheme.bodySmall,
              ),
            ),
          if (onContinueWithCity != null) ...[
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: onContinueWithCity,
              child: Text(ur ? 'شہر کے ساتھ جاری رکھیں' : 'Continue with city'),
            ),
          ],
        ],
      ),
    );
  }
}

/// Marks legal or safety copy that has not been reviewed by a qualified reviewer.
class HaqDraftBanner extends StatelessWidget {
  const HaqDraftBanner({super.key, this.note});

  /// Optional line shown under the draft title, such as what is not yet translated.
  final String? note;

  @override
  Widget build(BuildContext context) {
    final ur = isUrduContext(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF3E0),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE0A050)),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline, color: Color(0xFF8A4B00)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  ur
                      ? 'مسودہ، ابھی قانونی جائزہ نہیں ہوا'
                      : 'Draft, not yet legally reviewed',
                  style: const TextStyle(
                    color: Color(0xFF8A4B00),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (note != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    note!,
                    style: const TextStyle(
                      color: Color(0xFF8A4B00),
                      fontSize: 12,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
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
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.errorContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            liveRegion: true,
            child: Text(
              message,
              style: TextStyle(color: colors.onErrorContainer),
            ),
          ),
          if (actionLabel case final label?) ...[
            const SizedBox(height: 8),
            FilledButton(onPressed: onAction, child: Text(label)),
          ],
        ],
      ),
    );
  }
}

/// Shown beside any control whose backend call does not exist yet.
class HaqNotConnectedNote extends StatelessWidget {
  const HaqNotConnectedNote({super.key});

  @override
  Widget build(BuildContext context) {
    final ur = isUrduContext(context);
    return Text(
      ur ? 'ابھی منسلک نہیں ہے' : 'Not connected yet',
      style: Theme.of(context).textTheme.bodySmall
          ?.copyWith(fontStyle: FontStyle.italic),
    );
  }
}
