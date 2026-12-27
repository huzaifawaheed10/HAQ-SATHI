import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/signed_in_user.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../auth/presentation/authentication_controller.dart';
import '../data/account_deletion_repository.dart';
import '../domain/account_status.dart';
import 'account_resolution_controller.dart';

/// "Delete my account", with a warning and a second confirmation.
class DeleteAccountButton extends ConsumerStatefulWidget {
  const DeleteAccountButton({super.key});

  @override
  ConsumerState<DeleteAccountButton> createState() =>
      _DeleteAccountButtonState();
}

class _DeleteAccountButtonState extends ConsumerState<DeleteAccountButton> {
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    return TextButton(
      style: TextButton.styleFrom(
        foregroundColor: Theme.of(context).colorScheme.error,
      ),
      onPressed: _busy ? null : _delete,
      child: Text(text.deleteAccount),
    );
  }

  Future<bool> _confirm(String message, String yes, String no) async =>
      await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: Text(AppLocalizations.of(context).deleteAccount),
          content: SingleChildScrollView(child: Text(message)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: Text(no),
            ),
            TextButton(
              style: TextButton.styleFrom(
                foregroundColor: Theme.of(dialog).colorScheme.error,
              ),
              onPressed: () => Navigator.pop(dialog, true),
              child: Text(yes),
            ),
          ],
        ),
      ) ??
      false;

  Future<void> _delete() async {
    final owner = ref.read(signedInUserProvider);
    if (owner == null) return;
    final text = AppLocalizations.of(context);
    final role = switch (ref.read(accountResolutionProvider)) {
      AccountReady(:final account) => account.role,
      _ => AccountRole.citizen,
    };
    final warned = await _confirm(
      switch (role) {
        AccountRole.citizen => text.deleteAccountCitizen,
        AccountRole.lawyer => text.deleteAccountLawyer,
        AccountRole.admin => text.deleteAccountAdmin,
      },
      text.deleteAccountContinue,
      MaterialLocalizations.of(context).cancelButtonLabel,
    );
    if (!warned || !mounted) return;
    final sure = await _confirm(
      text.deleteAccountFinal,
      text.deleteAccountFinalYes,
      text.deleteAccountKeep,
    );
    if (!sure || !mounted) return;

    setState(() => _busy = true);
    // Kept now: the page may be gone when the server answers.
    final messenger = ScaffoldMessenger.of(context);
    final authentication = ref.read(authenticationControllerProvider.notifier);
    try {
      await ref.read(accountDeletionRepositoryProvider).delete(owner);
    } on AccountDeletionError catch (error) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(switch (error.failure) {
            AccountDeletionFailure.lastAdmin => text.deleteAccountLastAdmin,
            AccountDeletionFailure.notAvailable =>
              text.deleteAccountNotAvailable,
            AccountDeletionFailure.unconfirmed => text.deleteAccountUnconfirmed,
          }),
        ),
      );
      if (mounted) setState(() => _busy = false);
      return;
    }
    // Opened over a page, it closes first.
    if (mounted && ModalRoute.of(context) is PopupRoute) {
      Navigator.pop(context);
    }
    messenger.showSnackBar(SnackBar(content: Text(text.deleteAccountDone)));
    // Signing out also clears what the phone holds for this person.
    await authentication.signOut();
  }
}
