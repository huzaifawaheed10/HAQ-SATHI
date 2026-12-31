import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../app/router/route_access.dart';
import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/entry_page.dart';
import '../../../app/widgets/haq_parts.dart';
import '../../../app/widgets/lawyer_navigation.dart' show BottomBar;
import '../../../app/widgets/leave_scope.dart';
import '../../../core/theme/haq_icons.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../settings/presentation/settings_screen.dart' show SettingsButton;

/// The four pages of the administrator, in the order of the design.
enum AdminTab {
  overview(adminOverviewPath, HaqIcons.grid),
  lawyers(adminReviewPath, HaqIcons.shield),
  reports(adminReportsPath, HaqIcons.flag),
  content(adminContentPath, HaqIcons.book);

  const AdminTab(this.path, this.icon);
  final String path;
  final IconData icon;

  String label(AppLocalizations text) => switch (this) {
    overview => text.adminTabOverview,
    lawyers => text.adminTabLawyers,
    reports => text.adminTabReports,
    content => text.adminTabContent,
  };
}

/// One of the pages, with the tabs to the others at its bottom.
class AdminPage extends StatelessWidget {
  const AdminPage({
    super.key,
    required this.tab,
    this.title,
    this.head = const PageHead(),
    this.chip,
    this.onRefresh,
    required this.children,
  });
  final AdminTab tab;

  /// "Admin Console" when there is none.
  final String? title;
  final PageHead head;
  final Widget? chip;
  final Future<void> Function()? onRefresh;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    return EntryPage(
      title: title ?? text.adminConsole,
      head: head,
      long: true,
      chip: chip ?? HaqChip(text.adminSuper),
      action: const SettingsButton(),
      bottomNavigationBar: AdminNavigation(tab),
      onRefresh: onRefresh,
      children: [...children, const AdminFooter()],
    );
  }
}

/// What the pages of the administrator are for, at their end.
class AdminFooter extends StatelessWidget {
  const AdminFooter({super.key});

  @override
  Widget build(BuildContext context) => Text(
    AppLocalizations.of(context).adminFooter,
    textAlign: TextAlign.center,
    style: Theme.of(context).textTheme.labelSmall!
        .copyWith(color: HaqPalette.of(context).mute),
  );
}

/// The tabs of the administrator.
class AdminNavigation extends StatelessWidget {
  const AdminNavigation(this.tab, {super.key});
  final AdminTab tab;

  @override
  Widget build(BuildContext context) => BottomBar(
    child: NavigationBar(
      selectedIndex: tab.index,
      onDestinationSelected: (index) =>
          unawaited(LeaveScope.openTab(context, AdminTab.values[index].path)),
      destinations: [
        for (final tab in AdminTab.values)
          NavigationDestination(
            icon: Icon(tab.icon),
            label: tab.label(AppLocalizations.of(context)),
          ),
      ],
    ),
  );
}

/// A person in a list, with what can be done at the end of the row, or under
/// the text when the letters are large.
class AdminPerson extends StatelessWidget {
  const AdminPerson({
    super.key,
    required this.name,
    required this.lines,
    required this.action,
  });
  final String name;
  final List<String> lines;
  final Widget action;

  @override
  Widget build(BuildContext context) {
    final texts = Theme.of(context).textTheme;
    final quiet = texts.bodySmall!.copyWith(color: HaqPalette.of(context).mute);
    final what = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(name, style: texts.titleSmall),
        for (final line in lines) Text(line, style: quiet),
      ],
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: MediaQuery.textScalerOf(context).scale(16) > 21
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 6,
              children: [what, action],
            )
          : Row(
              spacing: 12,
              children: [
                Expanded(child: what),
                action,
              ],
            ),
    );
  }
}
