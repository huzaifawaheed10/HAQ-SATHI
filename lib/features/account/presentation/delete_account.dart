import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/signed_in_user.dart';
import '../../../app/widgets/haq_dialog.dart';
import '../../../app/widgets/haq_parts.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../auth/presentation/authentication_controller.dart';
import '../data/account_deletion_repository.dart';
import '../domain/account_status.dart';
import 'account_resolution_controller.dart';

/// "Delete my account", with a warning and a second confirmation. [context]
/// belongs to the page that asks.
Future<void> deleteMyAccount(BuildContext context, WidgetRef ref) async {
  final owner = ref.read(signedInUserProvider);
  if (owner == null) return;
  final text = AppLocalizations.of(context);
  final role = switch (ref.read(accountResolutionProvider)) {
    AccountReady(:final account) => account.role,
    _ => AccountRole.citizen,
  };
  // Kept now: the page may be gone when the server answers.
  final messenger = ScaffoldMessenger.of(context);
  final navigator = Navigator.of(context, rootNavigator: true);
  final authentication = ref.read(authenticationControllerProvider.notifier);
  final accounts = ref.read(accountDeletionRepositoryProvider);
  final warned = await _confirm(
    context,
    switch (role) {
      AccountRole.citizen => text.deleteAccountCitizen,
      AccountRole.lawyer => text.deleteAccountLawyer,
      AccountRole.admin => text.deleteAccountAdmin,
    },
    text.deleteAccountContinue,
    MaterialLocalizations.of(context).cancelButtonLabel,
  );
  if (!warned || !context.mounted) return;
  final sure = await _confirm(
    context,
    text.deleteAccountFinal,
    text.deleteAccountFinalYes,
    text.deleteAccountKeep,
  );
  if (!sure || !context.mounted) return;

  // Nothing else can be pressed while the server deletes.
  final waiting = DialogRoute<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const PopScope(
      canPop: false,
      child: Center(child: CircularProgressIndicator()),
    ),
  );
  navigator.push(waiting);
  String? problem;
  try {
    await accounts.delete(owner);
  } on AccountDeletionError catch (error) {
    problem = switch (error.failure) {
      AccountDeletionFailure.lastAdmin => text.deleteAccountLastAdmin,
      AccountDeletionFailure.notAvailable => text.deleteAccountNotAvailable,
      AccountDeletionFailure.filesLeft => text.deleteAccountFiles,
      AccountDeletionFailure.unconfirmed => text.deleteAccountUnconfirmed,
    };
  }
  if (waiting.isActive) navigator.removeRoute(waiting);
  messenger.showSnackBar(
    SnackBar(content: Text(problem ?? text.deleteAccountDone)),
  );
  // Signing out also clears what the phone holds for this person.
  if (problem == null) await authentication.signOut();
}

Future<bool> _confirm(
  BuildContext context,
  String message,
  String yes,
  String no,
) async =>
    await showDialog<bool>(
      context: context,
      builder: (dialog) => HaqDialog(
        title: Text(AppLocalizations.of(context).deleteAccount),
        content: SingleChildScrollView(child: Text(message)),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: Text(no),
          ),
          OutlinedButton(
            style: haqKey(
              dialog,
              kind: KeyKind.quietDanger,
              size: KeySize.medium,
            ),
            onPressed: () => Navigator.pop(dialog, true),
            child: Text(yes),
          ),
        ],
      ),
    ) ??
    false;

class DeleteAccountButton extends ConsumerWidget {
  const DeleteAccountButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => OutlinedButton(
    style: haqKey(context, kind: KeyKind.quietDanger),
    onPressed: () => deleteMyAccount(context, ref),
    child: Text(
      AppLocalizations.of(context).deleteAccount,
      textAlign: TextAlign.center,
    ),
  );
}
