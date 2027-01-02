import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../locale/app_locale_controller.dart';
import 'bell_button.dart';
import 'citizen_navigation.dart';
import 'entry_header.dart';
import 'leave_scope.dart';
import 'profile_button.dart';

/// A screen of the design: a coloured field with the title, the sheet of paper
/// that lies over its lower edge, and the bottom bar. The field scrolls away
/// with the sheet.
class EntryPage extends StatelessWidget {
  const EntryPage({
    super.key,
    required this.title,
    required this.children,
    this.head = const PageHead(),
    this.top,
    this.long = false,
    this.gap,
    this.first,
    this.wordmark = false,
    this.languagePill = false,
    this.chip,
    this.action,
    this.bell = false,
    this.showBackButton = false,
    this.leading,
    this.last = const [],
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

  /// The coloured field.
  final PageHead head;

  /// In place of the whole field, down to the first of the [children]. The
  /// [head] then only says its colour.
  final Widget? top;

  /// Whether the page has a lot to show. Its parts are closer together.
  final bool long;

  /// The room between two [children], where it is not the usual one.
  final double? gap;

  /// The room from the edge of the sheet to the first of the [children], where
  /// it is not the usual one.
  final double? first;

  /// See [PageField].
  final bool wordmark;
  final Widget? chip;
  final Widget? action;

  /// The bell at the end, for a lawyer or an administrator. A citizen has it on
  /// every page with the tabs.
  final bool bell;

  /// EN / اردو in the field. The other screens leave the language to the
  /// settings.
  final bool languagePill;

  /// An arrow back, for a page that the design does not show. On the others
  /// the Back button of the phone does it.
  final bool showBackButton;

  /// In place of the arrow.
  final Widget? leading;

  /// After the [children], at the lower edge of the screen when the page is
  /// short.
  final List<Widget> last;

  /// Stays under the content while it scrolls, as the buttons of the filters.
  final Widget? footer;
  final Widget? bottomNavigationBar;

  /// See [LeaveScope.backInside].
  final VoidCallback? backInside;

  @override
  Widget build(BuildContext context) {
    final canGoBack =
        showBackButton &&
        (ModalRoute.of(context)?.impliesAppBarDismissal ?? false);
    // My Profile has the tabs too, but none of them is chosen there.
    final hasTabs = switch (bottomNavigationBar) {
      CitizenNavigation(:final selectedIndex) => selectedIndex != null,
      _ => false,
    };
    final page = Scaffold(
      bottomNavigationBar: bottomNavigationBar,
      body: Builder(
        builder: (context) {
          final side = pageMargin(context);
          final between = gap ?? (long ? 13.0 : 22.0);
          final first =
              this.first ??
              switch (head.wide) {
                null => long ? 20.0 : 26.0,
                _ => head.overlap + (between < 20 ? 14 : 22),
              };
          Padding spaced(Widget child, double above) => Padding(
            padding: child is FullWidth
                ? EdgeInsets.only(top: above)
                : EdgeInsets.fromLTRB(side, above, side, 0),
            child: child,
          );
          const below = 24.0;
          Widget list = CustomScrollView(
            // A short page can be pulled down too.
            physics: onRefresh == null
                ? null
                : const AlwaysScrollableScrollPhysics(),
            slivers: [
              _OverTheTop(child: FieldStrip(head: head)),
              SliverList.list(
                children: [
                  for (final part in [
                    top ??
                        PageField(
                          title: title,
                          head: head,
                          gap: first,
                          wordmark: wordmark,
                          leading:
                              leading ??
                              (canGoBack ? const BackButton() : null),
                          start: head.titleBelow && languagePill
                              ? const AppLanguagePill()
                              : null,
                          chip: languagePill && !head.titleBelow
                              ? const AppLanguagePill()
                              : chip,
                          action: action,
                          profile: hasTabs
                              // An icon has room around it.
                              ? CitizenButtons(gap: action == null ? 8 : 0)
                              : bell
                              ? BellButton(gap: action == null ? 8 : 0)
                              : null,
                        ),
                    for (final (index, child) in children.indexed)
                      spaced(child, index == 0 ? 0 : between),
                    if (last.isEmpty) const SizedBox(height: below),
                  ])
                    _Kept(child: part),
                ],
              ),
              if (last.isNotEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: below),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final child in last) spaced(child, between),
                      ],
                    ),
                  ),
                ),
            ],
          );
          if (onRefresh case final refresh?) {
            list = _Refreshable(onRefresh: refresh, child: list);
          }
          // The page ends above the phone's own buttons.
          return SafeArea(
            top: false,
            left: false,
            right: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: list),
                if (footer case final footer?)
                  SafeArea(top: false, bottom: false, child: footer),
              ],
            ),
          );
        },
      ),
    );
    return LeaveScope(
      backInside: backInside,
      child: LongPage(long: long, child: page),
    );
  }
}

/// Keeps what is typed or opened in a part of the page while that part is
/// scrolled out of sight.
class _Kept extends StatefulWidget {
  const _Kept({required this.child});
  final Widget child;

  @override
  State<_Kept> createState() => _KeptState();
}

class _KeptState extends State<_Kept> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}

/// Lies over the top of a list and does not scroll with it. What the list
/// scrolls to, such as a field that is typed in, stops below it.
class _OverTheTop extends SingleChildRenderObjectWidget {
  const _OverTheTop({required super.child});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderOverTheTop();
}

class _RenderOverTheTop extends RenderSliverSingleBoxAdapter {
  @override
  void performLayout() {
    child!.layout(constraints.asBoxConstraints(), parentUsesSize: true);
    final height = child!.size.height;
    geometry = SliverGeometry(
      paintOrigin: constraints.overlap,
      paintExtent: math.min(height, constraints.remainingPaintExtent),
      layoutExtent: 0,
      maxPaintExtent: height,
      maxScrollObstructionExtent: height,
    );
  }

  @override
  double childMainAxisPosition(RenderBox child) => 0;
}

/// One of the parts of an [EntryPage] that is as wide as the screen and has its
/// own margins.
class FullWidth extends StatelessWidget {
  const FullWidth({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}

/// EN / اردو. It changes the language of the app.
class AppLanguagePill extends ConsumerWidget {
  const AppLanguagePill({super.key});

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
  Widget build(BuildContext context) => RefreshIndicator(
    onRefresh: widget.onRefresh,
    // Below the clock of the phone.
    edgeOffset: MediaQuery.paddingOf(context).top,
    child: widget.child,
  );
}
