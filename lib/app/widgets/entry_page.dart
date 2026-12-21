import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../locale/app_locale_controller.dart';

/// A scrollable, width-constrained form using the approved entry design colors.
class EntryPage extends ConsumerWidget {
  const EntryPage({
    super.key,
    required this.title,
    required this.children,
    this.compactHeader = false,
    this.bottomNavigationBar,
  });
  final String title;
  final List<Widget> children;
  final bool compactHeader;
  final Widget? bottomNavigationBar;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    bottomNavigationBar: bottomNavigationBar,
    appBar: AppBar(
      titleSpacing: compactHeader ? 0 : null,
      actions: [
        TextButton(
          style: compactHeader
              ? TextButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  padding: EdgeInsets.zero,
                )
              : null,
          onPressed: Localizations.localeOf(context).languageCode == 'en'
              ? null
              : () => ref.read(appLocaleProvider.notifier).select('en'),
          child: const Text('EN'),
        ),
        TextButton(
          style: compactHeader
              ? TextButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  padding: EdgeInsets.zero,
                )
              : null,
          onPressed: Localizations.localeOf(context).languageCode == 'ur'
              ? null
              : () => ref.read(appLocaleProvider.notifier).select('ur'),
          child: const Text('اردو'),
        ),
      ],
      title: compactHeader
          ? Text(
              title,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                fontFamily: 'PlusJakartaSans',
                fontFamilyFallback: const ['NotoNastaliqUrdu'],
              ),
              maxLines: 2,
            )
          : Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primary,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.balance,
                    size: 20,
                    color: Theme.of(context).colorScheme.onPrimary,
                  ),
                ),
                const SizedBox(width: 10),
                Flexible(child: Text(title, overflow: TextOverflow.ellipsis)),
              ],
            ),
    ),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: children,
          ),
        ),
      ),
    ),
  );
}

class EntryCard extends StatelessWidget {
  const EntryCard({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
    ),
    child: child,
  );
}
