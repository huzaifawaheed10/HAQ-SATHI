import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/router/route_access.dart';
import 'package:haqsathi/app/widgets/profile_button.dart';
import 'package:haqsathi/features/account/domain/account_status.dart';
import 'package:material_ui/material_ui.dart';

import 'app_harness.dart';
import 'design_frames.dart';
import 'feature_test_harness.dart';
import 'profile_fakes.dart';

/// A form of the app: how to reach it, what is typed into it, and where Back
/// leads from it.
final class AppForm {
  const AppForm(
    this.name, {
    this.account = eligibleCitizen,
    required this.open,
    required this.fill,
    required this.typed,
    required this.before,
    this.tab,
  });
  final String name;
  final AccountStatus account;
  final Future<void> Function(RunningApp app) open;
  final Future<void> Function(RunningApp app) fill;

  /// Still on the screen after "Keep editing".
  final Finder Function() typed;

  /// The path of the screen before the form.
  final String before;

  /// A bottom tab on the same screen, and what it opens.
  final (String, String)? tab;
}

/// Types [text] into [field] as a person does.
Future<void> typeInto(RunningApp app, Finder field, String text) async {
  await app.tester.ensureVisible(field);
  await app.tester.enterText(field, text);
  await settle(app.tester);
}

/// The field that holds [text].
Finder fieldWith(String text) => find.widgetWithText(TextField, text);

final appForms = <AppForm>[
  AppForm(
    'a request to a lawyer',
    open: (app) => app.go('$lawyerDirectoryPath/l1/request'),
    fill: (app) => typeInto(app, find.byType(TextField), 'My deposit'),
    typed: () => fieldWith('My deposit'),
    before: '$lawyerDirectoryPath/l1',
    tab: ('Rights', citizenRightsPath),
  ),
  AppForm(
    'a report about a lawyer',
    open: (app) => app.go('$lawyerDirectoryPath/l1/report'),
    fill: (app) => typeInto(app, find.byType(TextField), 'Asked for more'),
    typed: () => fieldWith('Asked for more'),
    before: '$lawyerDirectoryPath/l1',
    tab: ('Rights', citizenRightsPath),
  ),
  AppForm(
    'the citizen profile',
    open: (app) async {
      await app.go(citizenHistoryPath);
      await app.tap(find.byType(ProfileButton));
      await app.tap(find.byTooltip('Change my name'));
    },
    fill: (app) => typeInto(app, find.byType(TextField).first, 'New Name'),
    typed: () => fieldWith('New Name'),
    before: citizenHistoryPath,
    tab: ('Rights', citizenRightsPath),
  ),
  AppForm(
    'the lawyer application',
    open: (app) async {
      await app.go(lawyerApplicationStatusPath);
      await app.tapText('Start your application');
    },
    fill: (app) => typeInto(app, find.byType(TextField).first, '2019-77'),
    typed: () => fieldWith('2019-77'),
    before: lawyerApplicationStatusPath,
  ),
  AppForm(
    'the lawyer profile',
    account: verifiedLawyer,
    open: (app) async {
      await app.go(lawyerProfilePath);
      await app.tapText('Edit Profile');
    },
    fill: (app) => typeInto(app, find.byType(TextField).first, 'Mardan'),
    typed: () => fieldWith('Mardan'),
    before: lawyerRequestsPath,
    tab: ('Cases', lawyerCasesPath),
  ),
  AppForm(
    'a case update',
    account: verifiedLawyer,
    open: (app) => app.go(lawyerCasesPath),
    fill: (app) => typeInto(app, find.byType(TextField).last, 'Adjourned'),
    typed: () => fieldWith('Adjourned'),
    before: lawyerRequestsPath,
    tab: ('Earnings', lawyerEarningsPath),
  ),
  AppForm(
    'the reason for an action on a report',
    account: administrator,
    open: (app) async {
      await app.go(adminReportsPath);
      await app.tapText('Dismiss');
    },
    fill: (app) => typeInto(app, find.byType(TextField).last, 'No evidence'),
    typed: () => fieldWith('No evidence'),
    before: adminReportsPath,
  ),
  AppForm(
    'the reason for a rejected application',
    account: administrator,
    open: (app) async {
      await app.go(adminReviewPath);
      await app.tapText('Name not provided');
    },
    fill: (app) =>
        typeInto(app, find.byType(TextField).last, 'Not on the roll'),
    typed: () => fieldWith('Not on the roll'),
    before: adminReviewPath,
  ),
  AppForm(
    'a helpline',
    account: administrator,
    open: (app) async {
      await app.go(adminContentPath);
      await app.tapText('Add a helpline');
    },
    fill: (app) =>
        typeInto(app, find.byType(TextField).first, 'Synthetic line'),
    typed: () => fieldWith('Synthetic line'),
    before: adminContentPath,
  ),
];

/// Every place where a person types. A new case asks its own question before
/// it is dropped, so it is not in [appForms].
final typingPlaces = [
  ...appForms,
  AppForm(
    'a new case',
    account: verifiedLawyer,
    open: (app) async {
      await app.go(lawyerCasesPath);
      await app.tapText('New Case');
    },
    fill: (app) => typeInto(app, find.byType(TextField).first, 'Rent dispute'),
    typed: () => fieldWith('Rent dispute'),
    before: lawyerCasesPath,
  ),
  AppForm(
    'a report about a citizen',
    account: verifiedLawyer,
    open: (app) async {
      await app.go(lawyerRequestsPath);
      await chooseFromMenu(app.tester, 'Report this person');
    },
    fill: (app) => typeInto(app, find.byType(TextField).last, 'Threats'),
    typed: () => fieldWith('Threats'),
    before: lawyerRequestsPath,
  ),
  AppForm(
    'the name of a lawyer',
    open: (app) => app.go(lawyerDirectoryPath),
    fill: (app) => typeInto(app, find.byType(TextField).first, 'Khan'),
    typed: () => fieldWith('Khan'),
    before: lawyerDirectoryPath,
  ),
  AppForm(
    'a question about rights',
    open: (app) => app.go(citizenRightsPath),
    fill: (app) => typeInto(app, find.byType(TextField).first, 'arrested'),
    typed: () => fieldWith('arrested'),
    before: citizenRightsPath,
  ),
];
