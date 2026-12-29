import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../locale/app_locale_controller.dart';
import 'entry_header.dart';
import 'haq_parts.dart';
import 'leave_scope.dart';

/// A screen: the top bar of the design, the scrolling content under it, and the
/// bottom bar.
class EntryPage extends StatelessWidget {
  const EntryPage({
    super.key,
    required this.title,
    required this.children,
    this.gap = 0,
    this.wordmark = false,
    this.logo = false,
    this.languagePill = false,
    this.urgent = false,
    this.chip,
    this.action,
    this.under,
    this.showBackButton = false,
    this.leading,
    this.footer,
    this.bottomNavigationBar,
    this.backInside,
    this.onRefresh,
  });

  /// Loads the page's data again, on pulling down and on coming back to the
  /// app.
  final Future<void> Function()? onRefresh;
  final String title;
  final List<Widget> children;

  /// The room between two [children].
  final double gap;

  /// See [HaqTopBar].
  final bool wordmark;
  final bool logo;
  final bool urgent;
  final Widget? chip;
  final Widget? action;
  final Widget? under;

  /// EN / اردو at the end of the bar. The other screens leave the language to
  /// the settings.
  final bool languagePill;

  /// An arrow back, for a page that the design does not show. On the others
  /// the Back button of the phone does it.
  final bool showBackButton;

  /// In place of the arrow. The [title] then stands in the middle.
  final Widget? leading;

  /// Stays under the content while it scrolls, as the buttons of the filters.
  final Widget? footer;
  final Widget? bottomNavigationBar;

  /// See [LeaveScope.backInside].
  final VoidCallback? backInside;

  @override
  Widget build(BuildContext context) {
    Widget list = ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
      // A short page can be pulled down too.
      physics: onRefresh == null ? null : const AlwaysScrollableScrollPhysics(),
      children: [
        for (final (index, child) in children.indexed) ...[
          if (index > 0 && gap > 0) SizedBox(height: gap),
          child,
        ],
      ],
    );
    if (onRefresh case final refresh?) {
      list = _Refreshable(onRefresh: refresh, child: list);
    }
    final canGoBack =
        showBackButton &&
        (ModalRoute.of(context)?.impliesAppBarDismissal ?? false);
    final page = Scaffold(
      bottomNavigationBar: bottomNavigationBar,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          HaqTopBar(
            title: title,
            wordmark: wordmark,
            logo: logo,
            urgent: urgent,
            leading: leading ?? (canGoBack ? const BackButton() : null),
            centered: leading != null,
            chip: chip,
            action: languagePill ? const _LanguagePill() : action,
            under: under,
          ),
          Expanded(
            child: SafeArea(
              top: false,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: footer == null
                      ? list
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(child: list),
                            footer!,
                          ],
                        ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
    return LeaveScope(backInside: backInside, child: page);
  }
}

class _LanguagePill extends ConsumerWidget {
  const _LanguagePill();

  @override
  Widget build(BuildContext context, WidgetRef ref) => EntryLanguagePill(
    urdu: Localizations.localeOf(context).languageCode == 'ur',
    onSelect: (code) => ref.read(appLocaleProvider.notifier).select(code),
  );
}

class _Refreshable extends StatefulWidget {
  const _Refreshable({required this.onRefresh, required this.child});
  final Future<void> Function() onRefresh;
  final Widget child;

  @override
  State<_Refreshable> createState() => _RefreshableState();
}

class _RefreshableState extends State<_Refreshable> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: () => widget.onRefresh());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      RefreshIndicator(onRefresh: widget.onRefresh, child: widget.child);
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
  const EntryCard({
    super.key,
    this.title,
    this.end,
    this.menu,
    this.tight = false,
    this.plain = false,
    required this.child,
  });
  final String? title;

  /// The [title] is in the font of the text. The design has both.
  final bool plain;

  /// At the end of the row of the [title].
  final Widget? end;

  /// In the corner, after [end].
  final HaqMenu? menu;

  /// The [child] is made of chips or links. Each has room to tap above and
  /// below it, which takes the place of the space in the card.
  final bool tight;
  final Widget child;

  @override
  Widget build(BuildContext context) => menu == null
      ? _card(context)
      : Stack(
          children: [
            _card(context),
            // Its 48 dp to tap reach into the space around the first row.
            PositionedDirectional(top: 0, end: 0, child: menu!),
          ],
        );

  Widget _card(BuildContext context) => Container(
    width: double.infinity,
    padding: EdgeInsets.fromLTRB(
      14,
      tight && title == null ? 4 : 14,
      14,
      tight ? 4 : 14,
    ),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      boxShadow: const [
        BoxShadow(
          color: Color(0x0D0F281E),
          offset: Offset(0, 1),
          blurRadius: 2,
        ),
      ],
    ),
    child: title == null
        ? child
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title!,
                      style: plain
                          ? Theme.of(context).textTheme.labelLarge
                          : Theme.of(context).textTheme.titleSmall,
                    ),
                  ),
                  ?end,
                  if (menu != null) const SizedBox(width: 26),
                ],
              ),
              if (!tight) const SizedBox(height: 8),
              child,
            ],
          ),
  );
}

/// An [EntryCard] that opens something, with an arrow at its end.
class LinkCard extends StatelessWidget {
  const LinkCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.badge,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  /// Shown before the arrow.
  final Widget? badge;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = HaqPalette.of(context);
    // One button for screen readers with only its own text; without this its
    // tap and text merge into the page around it.
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: Material(
          color: theme.colorScheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: theme.colorScheme.outlineVariant),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(icon, color: p.green),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          subtitle,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: p.mute,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (badge case final badge?) ...[
                    const SizedBox(width: 8),
                    badge,
                  ],
                  Icon(Icons.chevron_right, color: p.mute),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
