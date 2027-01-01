import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n_context.dart';
import '../../../core/widgets/haq_widgets.dart';
import '../domain/session.dart';
import 'session_providers.dart';

class DeleteAccountScreen extends ConsumerStatefulWidget {
  const DeleteAccountScreen({super.key});

  @override
  ConsumerState<DeleteAccountScreen> createState() =>
      _DeleteAccountScreenState();
}

class _DeleteAccountScreenState extends ConsumerState<DeleteAccountScreen> {
  bool _understood = false;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final status = ref.watch(sessionProvider).value?.status;
    if (status?.role == AccountRole.admin) {
      return HaqScaffold(
        title: l.deleteAccount,
        children: [InfoNote(l.deleteAdminNote)],
      );
    }
    final lawyer = status?.lawyerStatus != null;
    return HaqScaffold(
      title: l.deleteAccount,
      children: [
        InfoNote(l.deleteForever, warning: true),
        HaqCard.column(
          title: l.deleteRemovedTitle,
          children: [
            BulletList([l.deleteRemoved1, l.deleteRemoved2, l.deleteRemoved3]),
            if (lawyer) BulletList([l.deleteRemovedLawyer]),
          ],
        ),
        HaqCard.column(
          title: l.deleteKeptTitle,
          children: [
            BulletList([l.deleteKept1, l.deleteKept2]),
            if (lawyer) BulletList([l.deleteKeptLawyer]),
          ],
        ),
        CheckboxListTile(
          value: _understood,
          onChanged: (value) => setState(() => _understood = value ?? false),
          controlAffinity: ListTileControlAffinity.leading,
          contentPadding: EdgeInsets.zero,
          title: Text(l.deleteUnderstand),
        ),
        ActionButton(
          l.deleteAccount,
          tone: ActionTone.danger,
          onPressed: !_understood
              ? null
              : () async {
                  final confirmed = await confirmDialog(
                    context,
                    title: l.deleteAccount,
                    message: l.deleteForever,
                    confirmLabel: l.deleteConfirm,
                    danger: true,
                  );
                  if (!confirmed) return;
                  await ref.read(sessionActionsProvider).deleteAccount();
                  if (context.mounted) {
                    showMessage(context, l.deleteDone);
                    context.go('/auth');
                  }
                },
        ),
      ],
    );
  }
}
