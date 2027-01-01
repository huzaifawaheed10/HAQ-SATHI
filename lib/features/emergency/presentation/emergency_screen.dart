import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n_context.dart';
import '../../../core/platform/device_services.dart';
import '../../../core/settings/app_settings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/haq_widgets.dart';
import '../../rights/domain/legal_content.dart';
import '../../rights/presentation/rights_providers.dart';
import '../domain/family_alert.dart';

class EmergencyScreen extends ConsumerStatefulWidget {
  const EmergencyScreen({super.key});

  @override
  ConsumerState<EmergencyScreen> createState() => _EmergencyScreenState();
}

class _EmergencyScreenState extends ConsumerState<EmergencyScreen> {
  late final _contact = TextEditingController(
    text: ref.read(settingsProvider).emergencyContact,
  );
  bool _addLocation = true;

  @override
  void dispose() {
    _contact.dispose();
    super.dispose();
  }

  Future<void> _alert() async {
    final l = context.l10n;
    final phone = _contact.text.trim();
    if (!isPlausiblePhone(phone)) return showMessage(context, l.invalidPhone);
    await ref.read(settingsProvider.notifier).setEmergencyContact(phone);
    GeoPoint? location;
    if (_addLocation) {
      final (_, point) = await ref.read(locationServiceProvider).current();
      location = point;
    }
    if (!mounted) return;
    final text = familyAlertText(
      l.familyAlertMessage,
      locationLabel: l.myLocation,
      location: location,
    );
    final confirmed = await confirmDialog(
      context,
      title: l.smsPreviewTo(phone),
      message: [
        text,
        if (_addLocation && location == null) l.locationNotAdded,
        l.smsYouSend,
      ].join('\n\n'),
      confirmLabel: l.openSms,
      danger: true,
    );
    if (!confirmed) return;
    final opened = await ref.read(externalAppsProvider).composeSms(phone, text);
    if (!opened && mounted) showMessage(context, l.noAppFound);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final content = ref.watch(legalContentProvider).value?.content;
    final guide = content?.guide;
    final sections = context.isUrdu ? guide?.urdu : guide?.english;
    final keyArticles = [
      for (final article in content?.articles ?? const <Article>[])
        if (const {'9', '10', '13', '14'}.contains(article.number)) article,
    ];
    final helplines = content?.helplines ?? const [];
    return HaqScaffold(
      title: l.arrestGuide,
      urgent: true,
      actions: [Pill(l.tabEmergency, tone: PillTone.onUrgent, round: true)],
      onRefresh: ref.read(legalContentProvider.notifier).refresh,
      children: [
        if (sections?.firstOrNull case final first?)
          HaqCard.column(
            title: first.title,
            children: [BulletList(first.items)],
          )
        else
          InfoNote(l.guidePending, warning: true),
        HaqCard.column(
          title: l.familyAlert,
          children: [
            LabeledField(
              label: l.emergencyContact,
              controller: _contact,
              hint: '03XX-XXXXXXX',
              ltr: true,
              keyboardType: TextInputType.phone,
              maxLength: 20,
            ),
            SwitchRow(
              label: l.addLocation,
              subtitle: l.addLocationBody,
              value: _addLocation,
              onChanged: (value) => setState(() => _addLocation = value),
            ),
            ActionButton(
              l.openFilledSms,
              tone: ActionTone.danger,
              icon: LucideIcons.messageSquareText,
              onPressed: _alert,
            ),
          ],
        ),
        HaqCard.column(
          title: l.helplines,
          children: [
            if (helplines.isEmpty)
              Text(l.noHelplines, style: context.text.bodySmall),
            for (final line in helplines)
              Row(
                spacing: 8,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(context.isUrdu ? line.nameUr : line.nameEn),
                        Text(line.jurisdiction, style: context.text.bodySmall),
                      ],
                    ),
                  ),
                  ActionButton(
                    l.callNumber(line.phone),
                    tone: ActionTone.soft,
                    expand: false,
                    onPressed: () async {
                      final opened = await ref
                          .read(externalAppsProvider)
                          .call(line.phone);
                      if (!opened && context.mounted) {
                        showMessage(context, l.noAppFound);
                      }
                    },
                  ),
                ],
              ),
          ],
        ),
        for (final section in sections?.skip(1) ?? const <Never>[])
          HaqCard.column(
            title: section.title,
            children: [BulletList(section.items)],
          ),
        if (guide != null)
          Text(l.reviewedBy(guide.reviewer), style: context.text.bodySmall),
        if (keyArticles.isNotEmpty)
          HaqCard.column(
            title: l.keyArticles,
            children: [
              for (final article in keyArticles)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    '${l.articleShort(article.number)} · '
                    '${article.title(urdu: context.isUrdu)}',
                    style: context.text.labelMedium,
                  ),
                  trailing: const Icon(LucideIcons.chevronRight),
                  onTap: () => context.push('/article/${article.number}'),
                ),
            ],
          ),
        ActionButton(
          l.findLawyer,
          tone: ActionTone.soft,
          onPressed: () async => context.go('/lawyers'),
        ),
        InfoNote(l.notAdvice),
      ],
    );
  }
}
