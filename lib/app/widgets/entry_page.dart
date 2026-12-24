import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../locale/app_locale_controller.dart';
import 'entry_header.dart';
import 'leave_scope.dart';

/// A scrollable, width-constrained form using the approved entry design colors.
class EntryPage extends ConsumerWidget {
  const EntryPage({
    super.key,
    required this.title,
    required this.children,
    this.compactHeader = false,
    this.bottomNavigationBar,
    this.brandedAppBar = false,
    this.header,
    this.showBackButton = true,
    this.backInside,
  });
  final String title;
  final List<Widget> children;
  final bool compactHeader;
  final Widget? bottomNavigationBar;

  /// When true, the top bar shows the HaqSathi wordmark on the left and the
  /// EN / اردو pill on the right, as in the design's top bars. Used by Ask
  /// Rights and Emergency Guide only; [title] is then not shown in the bar.
  final bool brandedAppBar;

  /// Optional heading strip placed between the top bar and the scrolling
  /// content. It stays fixed while the content scrolls.
  final Widget? header;

  /// Set to false on a screen reached by push that the design shows as a tab
  /// root (no back arrow). Only the branded top bar uses it.
  final bool showBackButton;

  /// See [LeaveScope.backInside].
  final VoidCallback? backInside;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ListView(
      padding: const EdgeInsets.all(20),
      children: children,
    );
    final page = Scaffold(
      bottomNavigationBar: bottomNavigationBar,
      appBar: brandedAppBar
          ? _brandedAppBar(context, ref)
          : _standardAppBar(context, ref),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: header == null
                ? list
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      header!,
                      Expanded(child: list),
                    ],
                  ),
          ),
        ),
      ),
    );
    return LeaveScope(backInside: backInside, child: page);
  }

  PreferredSizeWidget _brandedAppBar(BuildContext context, WidgetRef ref) {
    final p = HaqPalette.of(context);
    final urdu = Localizations.localeOf(context).languageCode == 'ur';
    return AppBar(
      titleSpacing: 16,
      automaticallyImplyLeading: showBackButton,
      backgroundColor: p.card,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: Border(bottom: BorderSide(color: p.line)),
      title: const EntryBrandWordmark(),
      actions: [
        EntryLanguagePill(
          urdu: urdu,
          onSelect: (code) => ref.read(appLocaleProvider.notifier).select(code),
        ),
      ],
    );
  }

  PreferredSizeWidget _standardAppBar(BuildContext context, WidgetRef ref) =>
      AppBar(
        // Close to the back arrow, but not to the edge when there is none.
        titleSpacing:
            compactHeader &&
                (ModalRoute.of(context)?.impliesAppBarDismissal ?? false)
            ? 0
            : null,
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
      );
}

/// The label of a field. It shrinks to fit where `labelText` would end in
/// dots, as on a narrow phone with large text.
class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    alignment: AlignmentDirectional.centerStart,
    child: Text(text),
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
