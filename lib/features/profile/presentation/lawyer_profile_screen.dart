import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n_context.dart';
import '../../../core/platform/device_services.dart';
import '../../../core/settings/app_settings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/haq_widgets.dart';
import '../../auth/domain/session.dart';
import '../../auth/presentation/session_providers.dart';
import '../../discovery/domain/lawyer.dart';
import '../../discovery/presentation/discovery_providers.dart';
import '../../emergency/domain/family_alert.dart';
import '../domain/profile.dart';
import 'citizen_profile_screen.dart';
import 'profile_providers.dart';
import 'settings_widgets.dart';

class LawyerProfileScreen extends ConsumerWidget {
  const LawyerProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final application = ref.watch(myApplicationProvider).value;
    return HaqScaffold(
      title: l.profile,
      actions: [Pill(l.licenseVerified, round: true)],
      children: [
        if (application != null)
          HaqCard.column(
            children: [
              KeyValueRow(l.barCouncil, application.barCouncil),
              KeyValueRow(
                l.licenseNumber,
                application.verifiedLicense ?? application.submittedLicense,
              ),
              Text(l.licenseLocked, style: context.text.bodySmall),
            ],
          ),
        const LawyerProfileEditor(),
        const DisplaySettingsCard(),
        const AccountActionsCard(),
      ],
    );
  }
}

/// Loads the lawyer's own profile and contact number, then shows the form.
class LawyerProfileEditor extends ConsumerWidget {
  const LawyerProfileEditor({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lawyer = ref.watch(myLawyerProfileProvider);
    final contacts = ref.watch(myContactsProvider);
    if (lawyer.hasValue && contacts.hasValue) {
      final value = lawyer.value;
      return value == null
          ? const SizedBox.shrink()
          : _Form(value, contacts.value, key: ValueKey(value.id));
    }
    return AsyncView(
      value: lawyer.hasError ? lawyer : contacts,
      onRetry: () {
        ref.invalidate(myLawyerProfileProvider);
        ref.invalidate(myContactsProvider);
      },
      builder: (_) => const SkeletonCards(),
    );
  }
}

class _Form extends ConsumerStatefulWidget {
  const _Form(this.lawyer, this.contacts, {super.key});

  final Lawyer lawyer;
  final Contacts? contacts;

  @override
  ConsumerState<_Form> createState() => _FormState();
}

class _FormState extends ConsumerState<_Form> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.lawyer.name);
  late final _phone = TextEditingController(text: widget.contacts?.phone);
  late final _years = TextEditingController(
    text: '${widget.lawyer.experienceYears}',
  );
  late final _fee = TextEditingController(
    text: formatRupees(widget.lawyer.feePaisa),
  );
  late final _bio = TextEditingController(text: widget.lawyer.bio);
  late final _education = TextEditingController(text: widget.lawyer.education);
  late final _courts = TextEditingController(
    text: widget.lawyer.courts.join('\n'),
  );
  late final _address = TextEditingController(
    text: widget.lawyer.officeAddress,
  );
  late final _hours = TextEditingController(text: widget.lawyer.officeHours);
  late final _highlights = TextEditingController(
    text: widget.lawyer.caseHighlights,
  );
  late String? _city = widget.lawyer.city.isEmpty ? null : widget.lawyer.city;
  late final Set<int> _areas = {
    for (final area in widget.lawyer.areas) area.id,
  };
  late final Set<String> _languages = widget.lawyer.languages.toSet();

  @override
  void dispose() {
    for (final controller in [
      _name, _phone, _years, _fee, _bio, _education, _courts, _address, //
      _hours, _highlights,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  static String? _text(TextEditingController controller) =>
      controller.text.trim().isEmpty ? null : controller.text.trim();

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final repository = ref.read(profileRepositoryProvider);
    await repository.saveBasic(
      widget.lawyer.id,
      name: _name.text.trim(),
      city: _city,
    );
    await repository.saveContacts(
      phone: _text(_phone),
      emergencyPhone: widget.contacts?.emergencyPhone,
    );
    // Compare with fresh data so an earlier partial save cannot conflict.
    final current = await repository.lawyer(widget.lawyer.id) ?? widget.lawyer;
    await repository.saveLawyer(
      current,
      LawyerProfileEdit(
        city: _city,
        experienceYears: int.parse(_years.text.trim()),
        feePaisa: parseRupees(_fee.text)!,
        areaIds: _areas,
        languages: _languages,
        courts: {
          for (final line in _courts.text.split('\n'))
            if (line.trim().isNotEmpty) line.trim(),
        },
        bio: _text(_bio),
        education: _text(_education),
        officeAddress: _text(_address),
        officeHours: _text(_hours),
        caseHighlights: _text(_highlights),
      ),
    );
    _refresh();
    if (mounted) showMessage(context, context.l10n.saved);
  }

  void _refresh() {
    ref.invalidate(myLawyerProfileProvider);
    ref.invalidate(myProfileProvider);
    ref.invalidate(myContactsProvider);
  }

  Future<void> _publishPin() async {
    final l = context.l10n;
    final confirmed = await confirmDialog(
      context,
      title: l.officePin,
      message: l.officePinBody,
      confirmLabel: l.publishPin,
    );
    if (!confirmed) return;
    final (_, point) = await ref.read(locationServiceProvider).current();
    if (point == null) {
      if (mounted) showMessage(context, l.locationOff);
      return;
    }
    await ref.read(profileRepositoryProvider).setOfficePin(point);
    _refresh();
    if (mounted) showMessage(context, l.saved);
  }

  void _toggle<T>(Set<T> set, T value) =>
      setState(() => set.contains(value) ? set.remove(value) : set.add(value));

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final areas = ref.watch(practiceAreasProvider).value ?? const [];
    final hasPin =
        ref.watch(myLawyerProfileProvider).value?.hasPin ??
        widget.lawyer.hasPin;
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 14,
        children: [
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
            validator: (value) => value.isEmpty || isPlausiblePhone(value)
                ? null
                : l.invalidPhone,
          ),
          CityField(
            city: _city,
            onChanged: (value) => setState(() => _city = value),
          ),
          FieldLabel(l.practiceAreas),
          ChoiceChips(
            options: {
              for (final area in areas)
                area.id: area.name(urdu: context.isUrdu),
            },
            selected: _areas,
            onSelected: (value) => _toggle(_areas, value),
          ),
          FieldLabel(l.languages),
          ChoiceChips(
            options: spokenLanguages,
            selected: _languages,
            onSelected: (value) => _toggle(_languages, value),
          ),
          LabeledField(
            label: l.yearsOfExperience,
            controller: _years,
            ltr: true,
            keyboardType: TextInputType.number,
            validator: (value) {
              final years = int.tryParse(value);
              return years == null || years < 0 || years > 70
                  ? l.invalidNumber
                  : null;
            },
          ),
          LabeledField(
            label: l.consultationFeeRupees,
            controller: _fee,
            ltr: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            validator: (value) =>
                parseRupees(value) == null ? l.invalidFee : null,
          ),
          LabeledField(
            label: l.about,
            controller: _bio,
            maxLines: 5,
            maxLength: 1000,
          ),
          LabeledField(
            label: l.education,
            controller: _education,
            maxLength: 500,
          ),
          LabeledField(
            label: l.courtsOnePerLine,
            controller: _courts,
            maxLines: 4,
            maxLength: 1000,
            validator: (value) =>
                value.split('\n').any((line) => line.trim().length > 160)
                ? l.courtTooLong
                : null,
          ),
          LabeledField(
            label: l.highlightsOnePerLine,
            controller: _highlights,
            maxLines: 4,
            maxLength: 1000,
          ),
          LabeledField(
            label: l.officeAddress,
            controller: _address,
            maxLines: 2,
            maxLength: 300,
          ),
          LabeledField(
            label: l.officeHours,
            controller: _hours,
            maxLength: 200,
          ),
          ActionButton(l.saveProfile, onPressed: _save),
          HaqCard.column(
            title: l.officePin,
            children: [
              Text(hasPin ? l.pinPublished : l.pinMissing),
              ActionButton(
                hasPin ? l.updatePin : l.publishPin,
                icon: LucideIcons.locateFixed,
                tone: ActionTone.outline,
                onPressed: _publishPin,
              ),
              if (hasPin)
                ActionButton(
                  l.removePin,
                  tone: ActionTone.dangerSoft,
                  onPressed: () async {
                    await ref
                        .read(profileRepositoryProvider)
                        .setOfficePin(null);
                    _refresh();
                  },
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Apply, wait for review, or correct a rejected application.
class LawyerApplicationScreen extends ConsumerStatefulWidget {
  const LawyerApplicationScreen({super.key});

  @override
  ConsumerState<LawyerApplicationScreen> createState() =>
      _LawyerApplicationScreenState();
}

class _LawyerApplicationScreenState
    extends ConsumerState<LawyerApplicationScreen> {
  final _form = GlobalKey<FormState>();
  final _license = TextEditingController();
  final _council = TextEditingController();

  @override
  void dispose() {
    _license.dispose();
    _council.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    await ref
        .read(profileRepositoryProvider)
        .apply(license: _license.text.trim(), barCouncil: _council.text.trim());
    ref.invalidate(myApplicationProvider);
    ref.invalidate(myLawyerProfileProvider);
    ref.invalidate(sessionProvider);
    await ref.read(settingsProvider.notifier).setRegisterAsLawyer(false);
    if (mounted) showMessage(context, context.l10n.applicationSent);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final status = ref.watch(sessionProvider).value?.status?.lawyerStatus;
    final application = ref.watch(myApplicationProvider).value;
    final canApply = status == null || status == LawyerStatus.rejected;
    return HaqScaffold(
      title: l.lawyerApplication,
      onRefresh: () async {
        ref.invalidate(sessionProvider);
        ref.invalidate(myApplicationProvider);
      },
      children: [
        switch (status) {
          LawyerStatus.pending => MessageState(
            icon: LucideIcons.hourglass,
            title: l.applicationPending,
            message: l.applicationPendingBody,
          ),
          LawyerStatus.rejected => InfoNote(
            l.applicationRejected(application?.rejectionReason ?? ''),
            warning: true,
          ),
          _ => InfoNote(l.applicationIntro),
        },
        if (canApply)
          Form(
            key: _form,
            child: Column(
              spacing: 14,
              children: [
                LabeledField(
                  label: l.licenseNumber,
                  controller: _license,
                  hint: application?.submittedLicense,
                  ltr: true,
                  maxLength: 120,
                  validator: (value) => value.isEmpty ? l.required : null,
                ),
                LabeledField(
                  label: l.barCouncil,
                  controller: _council,
                  hint: application?.barCouncil,
                  maxLength: 160,
                  validator: (value) => value.isEmpty ? l.required : null,
                ),
                ActionButton(
                  status == null ? l.submitReview : l.resubmit,
                  onPressed: _submit,
                ),
              ],
            ),
          ),
        if (status != null) ...[
          Text(l.completeProfile, style: context.text.titleSmall),
          const LawyerProfileEditor(),
        ],
        // Straight after sign-up there is no page to go back to.
        if (!context.canPop())
          ActionButton(
            l.openRights,
            tone: ActionTone.outline,
            onPressed: () async {
              await ref
                  .read(settingsProvider.notifier)
                  .setRegisterAsLawyer(false);
              if (context.mounted) context.go('/rights');
            },
          ),
      ],
    );
  }
}
