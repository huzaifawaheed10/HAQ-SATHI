import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../app/router/route_access.dart';
import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/entry_page.dart';
import '../../../app/widgets/haq_parts.dart';
import '../../../app/widgets/lawyer_navigation.dart' show BottomBar;
import '../../../app/widgets/leave_scope.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../settings/presentation/settings_screen.dart' show SettingsButton;

/// The four pages of the administrator, in the order of the design.
enum AdminTab {
  overview(adminOverviewPath),
  lawyers(adminReviewPath),
  reports(adminReportsPath),
  content(adminContentPath);

  const AdminTab(this.path);
  final String path;

  String label(AppLocalizations text) => switch (this) {
    overview => text.adminTabOverview,
    lawyers => text.adminTabLawyers,
    reports => text.adminTabReports,
    content => text.adminTabContent,
  };
}

/// One of the pages, with the tabs to the others in its bar.
class AdminPage extends StatelessWidget {
  const AdminPage({
    super.key,
    required this.tab,
    this.title,
    this.chip,
    this.onRefresh,
    required this.children,
  });
  final AdminTab tab;

  /// "Admin Console" when there is none.
  final String? title;
  final Widget? chip;
  final Future<void> Function()? onRefresh;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    return EntryPage(
      title: title ?? text.adminConsole,
      gap: 10,
      chip: chip ?? HaqChip(text.adminSuper, tone: HaqTone.gold),
      action: const SettingsButton(),
      under: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
        child: Wrap(
          spacing: 4,
          children: [
            for (final other in AdminTab.values)
              HaqChoice(
                label: other.label(text),
                selected: other == tab,
                quiet: true,
                onSelected: (_) =>
                    unawaited(LeaveScope.openTab(context, other.path)),
              ),
          ],
        ),
      ),
      bottomNavigationBar: const AdminFooter(),
      onRefresh: onRefresh,
      children: children,
    );
  }
}

/// The bar at the bottom of the administrator's pages. It has no buttons in
/// the design either.
class AdminFooter extends StatelessWidget {
  const AdminFooter({super.key});

  Widget _pill(BuildContext context) {
    final p = HaqPalette.of(context);
    return Flexible(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 3),
        decoration: BoxDecoration(
          color: p.mint,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          AppLocalizations.of(context).adminFooter,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.labelSmall!
              .copyWith(color: p.green)
              .apply(fontSizeDelta: 1),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => BottomBar(
    child: Material(
      color: Theme.of(context).colorScheme.surface,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [_pill(context)],
          ),
        ),
      ),
    ),
  );
}
