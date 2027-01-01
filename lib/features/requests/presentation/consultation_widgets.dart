import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/l10n_context.dart';
import '../../../core/platform/device_services.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/haq_widgets.dart';
import '../domain/consultation.dart';
import 'request_providers.dart';

String purposeLabel(BuildContext context, ConsultationPurpose purpose) =>
    switch (purpose) {
      ConsultationPurpose.emergency => context.l10n.purposeEmergency,
      ConsultationPurpose.legalIssue => context.l10n.purposeLegal,
      ConsultationPurpose.consultation => context.l10n.purposeConsult,
    };

class StatusPill extends StatelessWidget {
  const StatusPill(this.status, {super.key});

  final ConsultationStatus status;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return switch (status) {
      ConsultationStatus.sent => Pill(l.statusSent, tone: PillTone.gold),
      ConsultationStatus.accepted => Pill(l.statusAccepted),
      ConsultationStatus.declined => Pill(
        l.statusDeclined,
        tone: PillTone.urgent,
      ),
      ConsultationStatus.cancelled => Pill(
        l.statusCancelled,
        tone: PillTone.outline,
      ),
    };
  }
}

/// Call, WhatsApp and document actions after acceptance. The number is only
/// fetched when tapped, and only if its owner still shares it.
class ContactActions extends ConsumerWidget {
  const ContactActions(this.request, {super.key});

  final Consultation request;

  Future<void> _withPhone(
    BuildContext context,
    WidgetRef ref,
    Future<bool> Function(ExternalApps apps, String phone) open,
  ) async {
    final phone = await ref
        .read(consultationRepositoryProvider)
        .counterpartPhone(request.id);
    if (!context.mounted) return;
    if (phone == null) {
      ref.invalidate(consultationsProvider);
      return showMessage(context, context.l10n.phoneNotShared);
    }
    final opened = await open(ref.read(externalAppsProvider), phone);
    if (!opened && context.mounted) {
      showMessage(context, context.l10n.noAppFound);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        if (request.counterpartPhoneShared)
          Row(
            spacing: 8,
            children: [
              Expanded(
                child: ActionButton(
                  l.call,
                  icon: LucideIcons.phone,
                  onPressed: () => _withPhone(
                    context,
                    ref,
                    (apps, phone) => apps.call(phone),
                  ),
                ),
              ),
              Expanded(
                child: ActionButton(
                  l.whatsApp,
                  tone: ActionTone.soft,
                  onPressed: () => _withPhone(
                    context,
                    ref,
                    (apps, phone) => apps.whatsApp(phone),
                  ),
                ),
              ),
            ],
          )
        else
          Text(l.phoneNotShared, style: context.text.bodySmall),
        if (!request.iAmLawyer)
          ActionButton(
            l.shareDocument,
            icon: LucideIcons.share,
            tone: ActionTone.outline,
            onPressed: () => _shareDocument(context),
          ),
        if (request.myPhoneShared) WithdrawPhoneButton(request),
      ],
    );
  }

  Future<void> _shareDocument(BuildContext context) async {
    final confirmed = await confirmDialog(
      context,
      title: context.l10n.shareDocument,
      message: context.l10n.shareDocumentBody(request.counterpartName),
      confirmLabel: context.l10n.chooseFile,
    );
    if (!confirmed) return;
    final picked = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['pdf', 'jpg', 'jpeg', 'png'],
    );
    final path = picked.firstOrNull?.path;
    if (path == null) return;
    try {
      await SharePlus.instance.share(ShareParams(files: [XFile(path)]));
    } finally {
      // The picker leaves a private copy in the cache; do not keep documents.
      await File(path).delete().catchError((Object _) => File(path));
    }
  }
}

class WithdrawPhoneButton extends ConsumerWidget {
  const WithdrawPhoneButton(this.request, {super.key});

  final Consultation request;

  @override
  Widget build(BuildContext context, WidgetRef ref) => TextButton(
    onPressed: () => withdrawPhone(context, ref, request.id),
    child: Text(context.l10n.stopSharingPhone),
  );
}

Future<void> withdrawPhone(
  BuildContext context,
  WidgetRef ref,
  String requestId,
) async {
  final l = context.l10n;
  final confirmed = await confirmDialog(
    context,
    title: l.stopSharingPhone,
    message: l.stopSharingPhoneBody,
    confirmLabel: l.stopSharing,
  );
  if (!confirmed || !context.mounted) return;
  final done = await runAction(
    context,
    () => ref.read(consultationRepositoryProvider).withdrawPhone(requestId),
  );
  if (done) ref.invalidate(consultationsProvider);
}
