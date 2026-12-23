import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../app/locale/app_locale_controller.dart';
import '../../../app/theme/app_theme_mode_controller.dart';
import '../../../app/theme/app_text_size_controller.dart';
import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/entry_page.dart';
import '../../../app/widgets/feedback_states.dart';
import '../../../app/widgets/leave_scope.dart';
import '../../discovery/presentation/discovery_style.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../account/domain/account_status.dart';
import '../../account/presentation/account_resolution_controller.dart';
import '../../auth/domain/authentication_repository.dart';
import '../../auth/presentation/authentication_controller.dart';
import '../domain/citizen_profile.dart';
import 'citizen_profile_controller.dart';
import 'question_history_controller.dart';
import '../../../app/router/route_access.dart';
import '../../../app/router/signed_in_user.dart';

Color _green(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? const Color(0xFF67C49E)
    : AppTheme.forestGreen;

Color _mint(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? const Color(0xFF1A2E25)
    : const Color(0xFFE3EFE9);

class CitizenProfileScreen extends ConsumerWidget {
  const CitizenProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = AppLocalizations.of(context);
    final state = ref.watch(citizenProfileControllerProvider);
    final owner = ref.watch(citizenOwnerProvider);
    return EntryPage(
      title: text.profileTitle,
      brandedAppBar: true,
      header: EntryScreenHeader.neutral(title: text.profileTitle, pill: null),
      // Profile opens from the History tab, which the design keeps selected.
      bottomNavigationBar: const CitizenDiscoveryNavigation(selectedIndex: 3),
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (state is ProfileLoading) ...[
              const LinearProgressIndicator(),
              const SizedBox(height: 16),
              Text(text.profileLoading),
            ] else if (state is ProfileUnavailable) ...[
              if (state.detailsSaved) ...[
                Text(text.profilePartial),
                const SizedBox(height: 8),
              ],
              Text(switch (state.reason) {
                ProfileFailure.denied => text.profileAccessFailure,
                ProfileFailure.offline => text.authNetworkFailure,
                ProfileFailure.unavailable => text.profileLoadFailure,
              }),
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: () async {
                  if (state.reason == ProfileFailure.denied) {
                    await ref
                        .read(accountResolutionProvider.notifier)
                        .refreshCurrentAccount();
                  }
                  if (context.mounted) {
                    ref.invalidate(citizenProfileControllerProvider);
                  }
                },
                child: Text(text.retry),
              ),
            ] else if (state is ProfileReady) ...[
              _ProfileForm(key: ValueKey(owner), ready: state),
            ],
            const SizedBox(height: 12),
            const _AppearanceSettings(),
            const _LawyerApplicationLink(),
            const SizedBox(height: 12),
            Text(
              text.profileStorageNote,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            const _DeleteQuestionHistory(),
            TextButton(
              onPressed: () async {
                if (await LeaveScope.confirm(context, signingOut: true)) {
                  await ref
                      .read(authenticationControllerProvider.notifier)
                      .signOut();
                }
              },
              child: Text(text.signOut),
            ),
          ],
        ),
      ],
    );
  }
}

/// Opens the lawyer application status. Shown to a citizen with no
/// application, or a pending or rejected one; hidden from verified and
/// suspended lawyers and from any account that fails the citizen gate.
class _LawyerApplicationLink extends ConsumerWidget {
  const _LawyerApplicationLink();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final resolution = ref.watch(accountResolutionProvider);
    final auth = ref.watch(authenticationControllerProvider);
    if (resolution is! AccountReady ||
        citizenProfileOwner(resolution, auth) == null) {
      return const SizedBox.shrink();
    }
    final urdu = Localizations.localeOf(context).languageCode == 'ur';
    String t(String en, String ur) => urdu ? ur : en;
    final status = switch (resolution.account.lawyerStatus) {
      null => t('Not applied yet', 'ابھی درخواست نہیں دی'),
      LawyerApplicationStatus.pending => t('Pending review', 'جائزہ زیر التوا'),
      LawyerApplicationStatus.rejected => t('Rejected', 'مسترد'),
      LawyerApplicationStatus.verified ||
      LawyerApplicationStatus.suspended => null,
    };
    if (status == null) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final p = HaqPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      // One button for screen readers with only the link's own text; without
      // this its tap and text merge into the page around it.
      child: MergeSemantics(
        child: Semantics(
          button: true,
          // The same surface, border and radius as EntryCard, with a ripple.
          child: Material(
            color: theme.colorScheme.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: theme.colorScheme.outlineVariant),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => context.push(lawyerApplicationStatusPath),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Icon(Icons.badge_outlined, color: p.green),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            AppLocalizations.of(context).lawyerApplicationTitle,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            status,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: p.mute,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right, color: p.mute),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DeleteQuestionHistory extends ConsumerWidget {
  const _DeleteQuestionHistory();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = AppLocalizations.of(context);
    final state = ref.watch(questionHistoryControllerProvider);
    final owner = citizenProfileOwner(
      ref.watch(accountResolutionProvider),
      ref.watch(authenticationControllerProvider),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (state == HistoryDeletion.deleting) const LinearProgressIndicator(),
        if (state == HistoryDeletion.deleted) Text(text.questionHistoryDeleted),
        if (state == HistoryDeletion.unconfirmed)
          Text(text.questionHistoryUnconfirmed),
        OutlinedButton(
          onPressed: owner == null || state == HistoryDeletion.deleting
              ? null
              : () async {
                  final confirmed = await showDialog<bool>(
                    context: context,
                    builder: (dialogContext) => AlertDialog(
                      title: Text(text.deleteQuestionHistory),
                      content: Text(text.deleteQuestionHistoryConfirmation),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(dialogContext, false),
                          child: Text(
                            MaterialLocalizations.of(context).cancelButtonLabel,
                          ),
                        ),
                        FilledButton(
                          onPressed: () => Navigator.pop(dialogContext, true),
                          child: Text(text.deleteQuestionHistory),
                        ),
                      ],
                    ),
                  );
                  if (!context.mounted || confirmed != true) return;
                  final current = citizenProfileOwner(
                    ref.read(accountResolutionProvider),
                    ref.read(authenticationControllerProvider),
                  );
                  if (current == owner) {
                    await ref
                        .read(questionHistoryControllerProvider.notifier)
                        .delete();
                  }
                },
          child: Text(text.deleteQuestionHistory),
        ),
      ],
    );
  }
}

class _AppearanceSettings extends ConsumerWidget {
  const _AppearanceSettings();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final urdu = Localizations.localeOf(context).languageCode == 'ur';
    final dark = Theme.of(context).brightness == Brightness.dark;
    final largeText = ref.watch(appLargeTextProvider);
    final text = AppLocalizations.of(context);
    return EntryCard(
      // The switch and the chips draw their ripple on it.
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              text.settingsTitle,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(text.settingsLanguage),
            const SizedBox(height: 4),
            Wrap(
              spacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('English'),
                  selected: !urdu,
                  onSelected: (_) =>
                      ref.read(appLocaleProvider.notifier).select('en'),
                ),
                ChoiceChip(
                  label: const Text('اردو'),
                  selected: urdu,
                  onSelected: (_) =>
                      ref.read(appLocaleProvider.notifier).select('ur'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(text.settingsTextSize),
            const SizedBox(height: 4),
            Wrap(
              spacing: 8,
              children: [
                ChoiceChip(
                  label: Text(text.settingsTextNormal),
                  selected: !largeText,
                  onSelected: (_) =>
                      ref.read(appLargeTextProvider.notifier).select(false),
                ),
                ChoiceChip(
                  label: Text(text.settingsTextLarge),
                  selected: largeText,
                  onSelected: (_) =>
                      ref.read(appLargeTextProvider.notifier).select(true),
                ),
              ],
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(text.settingsDarkMode),
              value: dark,
              onChanged: ref.read(appThemeModeProvider.notifier).selectDark,
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileForm extends ConsumerStatefulWidget {
  const _ProfileForm({super.key, required this.ready});
  final ProfileReady ready;

  @override
  ConsumerState<_ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends ConsumerState<_ProfileForm> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(
    text: widget.ready.profile.displayName,
  );
  late final _city = TextEditingController(text: widget.ready.profile.city);
  late final _phone = TextEditingController(text: widget.ready.profile.phone);
  late final _emergency = TextEditingController(
    text: widget.ready.profile.emergencyPhone,
  );

  @override
  void dispose() {
    _name.dispose();
    _city.dispose();
    _phone.dispose();
    _emergency.dispose();
    super.dispose();
  }

  CitizenProfile get _draft => widget.ready.profile.edited(
    displayName: _name.text,
    city: _city.text,
    phone: _phone.text,
    emergencyPhone: _emergency.text,
  );

  void _submit() {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final draft = _draft;
    // Keep the visible fields consistent with trimmed values sent on save.
    _name.text = draft.displayName ?? '';
    _city.text = draft.city ?? '';
    _phone.text = draft.phone ?? '';
    _emergency.text = draft.emergencyPhone ?? '';
    ref
        .read(citizenProfileControllerProvider.notifier)
        .save(widget.ready, draft);
  }

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final ready = widget.ready;
    final saving = ready.save == ProfileSave.saving;
    final canSave = ready.canSave(_draft);
    final retry = ready.retryDetails || ready.retryContacts;
    final message = switch (ready.save) {
      ProfileSave.saved when !canSave => text.profileSaved,
      ProfileSave.detailsUnconfirmed => text.profileDetailsFailure,
      ProfileSave.contactsUnconfirmed => text.profileContactsFailure,
      ProfileSave.partial => text.profilePartial,
      _ => null,
    };
    return UnsavedEntries(
      hasEntries: () =>
          !ready.profile.sameDetails(_draft) ||
          !ready.profile.sameContacts(_draft),
      busy: saving,
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Identity(profile: ready.profile),
            const SizedBox(height: 12),
            Text(text.profileOptional, style: theme.textTheme.bodySmall),
            _field(text.profileName, _name),
            _field(
              text.profilePhone,
              _phone,
              phone: true,
              helper: text.profilePhoneHelper,
            ),
            _field(text.profileCity, _city),
            _field(text.profileEmergency, _emergency, phone: true, last: true),
            const _FamilyAlertRow(),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _mint(context),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                text.profilePrivacy,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: _green(context),
                  height: 1.5,
                ),
              ),
            ),
            if (message != null) ...[
              const SizedBox(height: 12),
              Semantics(
                liveRegion: true,
                child: Text(
                  message,
                  style: TextStyle(
                    color: retry ? theme.colorScheme.error : _green(context),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),
            if (saving) const LinearProgressIndicator(),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: HaqPalette.of(context).green,
                minimumSize: const Size(0, 48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: canSave ? _submit : null,
              child: Text(
                saving
                    ? text.profileSaving
                    : retry
                    ? text.retry
                    : text.profileSave,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _field(
    String label,
    TextEditingController controller, {
    bool phone = false,
    bool last = false,
    String? helper,
  }) {
    final text = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ExcludeSemantics(
            child: Text(label, style: theme.textTheme.labelLarge),
          ),
          const SizedBox(height: 6),
          Semantics(
            label: label,
            child: TextFormField(
              controller: controller,
              enabled: widget.ready.save != ProfileSave.saving,
              keyboardType: phone ? TextInputType.phone : TextInputType.text,
              textDirection: phone ? TextDirection.ltr : null,
              textInputAction: last
                  ? TextInputAction.done
                  : TextInputAction.next,
              autocorrect: false,
              enableSuggestions: false,
              enableIMEPersonalizedLearning: false,
              onChanged: (_) => setState(() {}),
              autovalidateMode: AutovalidateMode.onUserInteraction,
              validator: (value) {
                if (phone) {
                  return CitizenProfile.validPhone(value)
                      ? null
                      : text.profilePhoneError;
                }
                return CitizenProfile.validText(value)
                    ? null
                    : text.profileTextError;
              },
              decoration: InputDecoration(
                helperText: helper,
                helperMaxLines: 4,
                errorMaxLines: 8,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 14,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                enabledBorder: OutlineInputBorder(
                  borderSide: BorderSide(
                    color: theme.colorScheme.outlineVariant,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Identity extends StatelessWidget {
  const _Identity({required this.profile});
  final CitizenProfile profile;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = AppLocalizations.of(context);
    final name = profile.displayName?.trim() ?? '';
    final parts = name.split(RegExp(r'\s+'));
    final provider = switch (profile.linkedProvider) {
      AuthenticationProvider.google => text.profileSignedInGoogle,
      AuthenticationProvider.facebook => text.profileSignedInFacebook,
      null => null,
    };
    // Nastaliq letters are much taller than Latin ones: at the theme's line
    // heights the name ran into the sign-in line under it. In Urdu both lines
    // get the font's full height; English keeps the theme's heights.
    final lineHeight = Localizations.localeOf(context).languageCode == 'ur'
        ? AppTheme.urduLineHeight
        : null;
    return Row(
      children: [
        ExcludeSemantics(
          child: Container(
            width: 48,
            height: 48,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppTheme.forestGreen,
              borderRadius: BorderRadius.circular(16),
            ),
            child: name.isEmpty
                ? const Icon(Icons.person_outline, color: Colors.white)
                : FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      (parts.first.characters.first +
                              (parts.length > 1
                                  ? parts.last.characters.first
                                  : ''))
                          .toUpperCase(),
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name.isEmpty ? text.citizenChoice : name,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  height: lineHeight,
                ),
              ),
              if (provider != null)
                Text(
                  provider,
                  style: theme.textTheme.bodySmall?.copyWith(
                    height: lineHeight,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _FamilyAlertRow extends StatelessWidget {
  const _FamilyAlertRow();

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(text.profileFamilyAlert, style: theme.textTheme.labelLarge),
          const SizedBox(height: 6),
          const HaqNotConnectedNote(),
        ],
      ),
    );
  }
}
