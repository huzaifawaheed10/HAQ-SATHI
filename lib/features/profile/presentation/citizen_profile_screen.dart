import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n_context.dart';
import '../../../core/settings/app_settings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/haq_widgets.dart';
import '../../auth/presentation/account_state_screens.dart';
import '../../auth/presentation/session_providers.dart';
import '../../discovery/presentation/discover_screen.dart';
import '../../discovery/presentation/discovery_providers.dart';
import '../../emergency/domain/family_alert.dart';
import '../../requests/presentation/request_providers.dart';
import '../../rights/presentation/rights_providers.dart';
import 'profile_providers.dart';
import 'settings_widgets.dart';

class CitizenProfileScreen extends ConsumerWidget {
  const CitizenProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final session = ref.watch(sessionProvider).value;
    final signedIn = session?.status?.hasCurrentConsent ?? false;
    final profile = ref.watch(myProfileProvider);
    final contacts = ref.watch(myContactsProvider);
    return HaqScaffold(
      title: l.myProfile,
      children: [
        if (!signedIn)
          const SignInPrompt()
        else if (profile.hasValue && contacts.hasValue)
          _ProfileForm(
            key: ValueKey(session!.user.id),
            name: profile.value?.name ?? '',
            city: profile.value?.city,
            phone: contacts.value?.phone,
            emergency: contacts.value?.emergencyPhone,
            method: session.user.method,
          )
        else
          AsyncView(
            value: profile.hasError ? profile : contacts,
            onRetry: () {
              ref.invalidate(myProfileProvider);
              ref.invalidate(myContactsProvider);
            },
            builder: (_) => const SkeletonCards(),
          ),
        const DisplaySettingsCard(),
        if (signedIn) ...[
          InfoNote(l.storedNote),
          ActionButton(
            l.deleteHistory,
            tone: ActionTone.dangerSoft,
            icon: LucideIcons.trash2,
            onPressed: () async {
              final confirmed = await confirmDialog(
                context,
                title: l.deleteHistory,
                message: l.deleteHistoryBody,
                confirmLabel: l.delete,
                danger: true,
              );
              if (!confirmed) return;
              await ref
                  .read(questionHistoryRepositoryProvider)
                  .deleteAll(session!.user.id);
              ref.invalidate(questionHistoryProvider);
              if (context.mounted) showMessage(context, l.deleted);
            },
          ),
          ActionButton(
            l.iAmLawyer,
            tone: ActionTone.outline,
            onPressed: () async => context.push('/lawyer-application'),
          ),
        ],
        const AccountActionsCard(),
      ],
    );
  }
}

class _ProfileForm extends ConsumerStatefulWidget {
  const _ProfileForm({
    required this.name,
    required this.city,
    required this.phone,
    required this.emergency,
    required this.method,
    super.key,
  });

  final String name;
  final String? city;
  final String? phone;
  final String? emergency;
  final String? method;

  @override
  ConsumerState<_ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends ConsumerState<_ProfileForm> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.name);
  late final _phone = TextEditingController(text: widget.phone);
  late final _emergency = TextEditingController(text: widget.emergency);
  late String? _city = widget.city;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _emergency.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final repository = ref.read(profileRepositoryProvider);
    String? text(TextEditingController controller) =>
        controller.text.trim().isEmpty ? null : controller.text.trim();
    await repository.saveBasic(
      ref.read(userIdProvider)!,
      name: _name.text.trim(),
      city: _city,
    );
    await repository.saveContacts(
      phone: text(_phone),
      emergencyPhone: text(_emergency),
    );
    final settings = ref.read(settingsProvider.notifier);
    await settings.setEmergencyContact(text(_emergency));
    await ref.read(lawyerFilterProvider.notifier).chooseCity(_city);
    ref.invalidate(myProfileProvider);
    ref.invalidate(myContactsProvider);
    if (mounted) showMessage(context, context.l10n.saved);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    String? phone(String value) =>
        value.isEmpty || isPlausiblePhone(value) ? null : l.invalidPhone;
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 14,
        children: [
          Row(
            spacing: 12,
            children: [
              InitialsAvatar(widget.name),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.name, style: context.text.titleMedium),
                    Text(switch (widget.method) {
                      'google' => l.signedInWith('Google'),
                      'facebook' => l.signedInWith('Facebook'),
                      _ => l.signedInWith(l.email),
                    }, style: context.text.bodySmall),
                    Text(
                      l.activitySummary(
                        ref.watch(consultationsProvider).value?.length ?? 0,
                        ref.watch(questionHistoryProvider).value?.length ?? 0,
                      ),
                      style: context.text.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          LabeledField(
            label: l.fullName,
            controller: _name,
            maxLength: 120,
            validator: (value) => value.isEmpty ? l.required : null,
          ),
          LabeledField(
            label: l.phoneShared,
            controller: _phone,
            hint: '03XX-XXXXXXX',
            ltr: true,
            maxLength: 20,
            keyboardType: TextInputType.phone,
            validator: phone,
          ),
          CityField(
            city: _city,
            onChanged: (value) => setState(() => _city = value),
          ),
          LabeledField(
            label: l.emergencyContact,
            controller: _emergency,
            hint: '03XX-XXXXXXX',
            ltr: true,
            maxLength: 20,
            keyboardType: TextInputType.phone,
            validator: phone,
          ),
          ActionButton(l.saveProfile, onPressed: _save),
        ],
      ),
    );
  }
}

class CityField extends StatelessWidget {
  const CityField({required this.city, required this.onChanged, super.key});

  final String? city;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 6,
    children: [
      FieldLabel(context.l10n.city),
      SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          icon: const Icon(LucideIcons.building2),
          label: Text(city ?? context.l10n.chooseCity),
          onPressed: () async {
            final picked = await pickCity(context, allowAll: false);
            if (picked != null) onChanged(picked);
          },
        ),
      ),
    ],
  );
}
