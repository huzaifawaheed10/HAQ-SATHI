import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/route_access.dart';
import '../../../app/router/signed_in_user.dart';
import '../../../app/widgets/citizen_navigation.dart';
import '../../../app/widgets/city_field.dart';
import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/entry_page.dart';
import '../../../app/widgets/haq_parts.dart';
import '../../../app/widgets/leave_scope.dart';
import '../../../app/widgets/settings_card.dart';
import '../../../core/text/bidi_isolate.dart';
import '../../../core/theme/app_theme.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../account/presentation/account_resolution_controller.dart';
import '../../auth/domain/authentication_repository.dart';
import '../../notices/presentation/notices_badge.dart';
import '../../rights/data/question_repository.dart';
import '../../rights/presentation/question_keeper.dart';
import '../domain/citizen_profile.dart';
import 'citizen_profile_controller.dart';

/// "My Profile" (design 16). It opens from the name on History.
class CitizenProfileScreen extends ConsumerWidget {
  const CitizenProfileScreen({super.key, this.focusPhone = false});

  /// Opened to add a phone number.
  final bool focusPhone;

  Future<void> _retry(WidgetRef ref, ProfileFailure reason) async {
    if (reason == ProfileFailure.denied) {
      await ref
          .read(accountResolutionProvider.notifier)
          .refreshCurrentAccount();
    }
    if (ref.context.mounted) ref.invalidate(citizenProfileControllerProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = AppLocalizations.of(context);
    final state = ref.watch(citizenProfileControllerProvider);
    final owner = ref.watch(citizenOwnerProvider);
    return EntryPage(
      // What takes the place of the form is read from the top.
      key: ValueKey(state is ProfileReady),
      title: text.myProfile,
      chip: HaqChip(text.citizenChoice),
      gap: 10,
      // It belongs to the History tab, which the design keeps selected.
      bottomNavigationBar: const CitizenNavigation(selectedIndex: 3),
      children: [
        ...switch (state) {
          ProfileLoading() => [
            const LinearProgressIndicator(),
            Text(text.profileLoading),
            const _Settings(),
          ],
          ProfileUnavailable(:final reason, :final detailsSaved) => [
            if (detailsSaved) Text(text.profilePartial),
            Text(switch (reason) {
              ProfileFailure.denied => text.profileAccessFailure,
              ProfileFailure.offline => text.authNetworkFailure,
              ProfileFailure.unavailable => text.profileLoadFailure,
              ProfileFailure.nameLocked => text.profileNameLocked,
            }),
            OutlinedButton(
              onPressed: () => _retry(ref, reason),
              child: Text(text.retry),
            ),
            const _Settings(),
          ],
          ProfileReady() => [
            _ProfileForm(
              key: ValueKey(owner),
              ready: state,
              focusPhone: focusPhone,
            ),
          ],
        },
        if (owner != null) _DeleteHistory(owner),
      ],
    );
  }
}

/// The settings of the design, and the way to the others.
class _Settings extends ConsumerWidget {
  const _Settings();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = AppLocalizations.of(context);
    final owner = ref.watch(citizenOwnerProvider);
    final news = owner == null ? 0 : newNotices(ref, owner);
    return SettingsCard(
      more: HaqLinkRow(
        label: text.settingsMore,
        end: news == 0
            ? null
            : HaqChip(text.noticesNew(news), tone: HaqTone.red),
        onTap: () => context.push(settingsPath),
      ),
    );
  }
}

/// Deletes the questions of [owner], from the account and from the phone.
class _DeleteHistory extends ConsumerWidget {
  const _DeleteHistory(this.owner);
  final String owner;

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final text = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final questions = ref.read(questionRepositoryProvider);
    final sure = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(text.historyDeleteTitle),
        content: Text(text.historyDeleteWhat),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: Text(MaterialLocalizations.of(dialog).cancelButtonLabel),
          ),
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: HaqPalette.of(dialog).redInk,
            ),
            onPressed: () => Navigator.pop(dialog, true),
            child: Text(text.historyDeleteYes),
          ),
        ],
      ),
    );
    if (sure != true) return;
    var deleted = true;
    try {
      await questions.deleteAll(owner);
    } catch (_) {
      deleted = false;
    }
    if (context.mounted) ref.invalidate(savedQuestionsProvider(owner));
    messenger.showSnackBar(
      SnackBar(
        content: Text(deleted ? text.historyDeleted : text.historyNotDeleted),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = HaqPalette.of(context);
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        foregroundColor: Theme.of(context).brightness == Brightness.light
            ? const Color(0xFFDC2626)
            : p.redInk,
        side: BorderSide(color: p.redLine),
      ),
      onPressed: () => _delete(context, ref),
      child: Text(AppLocalizations.of(context).historyDelete),
    );
  }
}

class _ProfileForm extends ConsumerStatefulWidget {
  const _ProfileForm({
    super.key,
    required this.ready,
    required this.focusPhone,
  });
  final ProfileReady ready;
  final bool focusPhone;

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

  /// The design shows the name and no field for it. The field comes with the
  /// pencil, or while there is no name.
  late bool _naming = (widget.ready.profile.displayName ?? '').isEmpty;
  bool _nameTapped = false;

  /// Save was tapped while everything was saved.
  bool _nothingToSave = false;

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

  void _changed() => setState(() => _nothingToSave = false);

  void _submit() {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final draft = _draft;
    if (!widget.ready.canSave(draft)) {
      setState(() => _nothingToSave = true);
      return;
    }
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
      _ when _nothingToSave => text.profileSaved,
      ProfileSave.saved when !canSave => text.profileSaved,
      ProfileSave.detailsUnconfirmed => text.profileDetailsFailure,
      ProfileSave.contactsUnconfirmed => text.profileContactsFailure,
      ProfileSave.partial => text.profilePartial,
      ProfileSave.nameLocked => text.profileNameLocked,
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
          spacing: 10,
          children: [
            _Identity(
              profile: ready.profile,
              onRename: _naming
                  ? null
                  : () => setState(() => _naming = _nameTapped = true),
            ),
            if (_naming) _field(text.profileName, _name, focus: _nameTapped),
            _field(
              text.profilePhone,
              _phone,
              phone: true,
              focus: widget.focusPhone,
            ),
            LabeledField(
              label: text.profileCity,
              child: CityField(
                controller: _city,
                enabled: !saving,
                maxLength: 120,
                validator: (value) => CitizenProfile.validText(value)
                    ? null
                    : text.profileTextError,
                onChanged: _changed,
              ),
            ),
            _field(text.profileEmergency, _emergency, phone: true, last: true),
            const _Settings(),
            HaqNote(text.profileStored),
            if (message != null)
              Semantics(
                liveRegion: true,
                child: Text(
                  message,
                  style: TextStyle(
                    color: retry
                        ? theme.colorScheme.error
                        : HaqPalette.of(context).green,
                  ),
                ),
              ),
            if (saving) const LinearProgressIndicator(),
            FilledButton(
              onPressed: saving ? null : _submit,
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
    bool focus = false,
  }) {
    final text = AppLocalizations.of(context);
    return LabeledField(
      label: label,
      child: TextFormField(
        controller: controller,
        autofocus: focus,
        enabled: widget.ready.save != ProfileSave.saving,
        keyboardType: phone ? TextInputType.phone : TextInputType.text,
        textDirection: phone ? TextDirection.ltr : null,
        textInputAction: last ? TextInputAction.done : TextInputAction.next,
        autocorrect: false,
        enableSuggestions: false,
        enableIMEPersonalizedLearning: false,
        onChanged: (_) => _changed(),
        autovalidateMode: AutovalidateMode.onUserInteraction,
        validator: (value) {
          if (phone) {
            return CitizenProfile.validPhone(value)
                ? null
                : text.profilePhoneError;
          }
          return CitizenProfile.validText(value) ? null : text.profileTextError;
        },
        decoration: const InputDecoration(errorMaxLines: 8),
      ),
    );
  }
}

class _Identity extends StatelessWidget {
  const _Identity({required this.profile, required this.onRename});
  final CitizenProfile profile;
  final VoidCallback? onRename;

  @override
  Widget build(BuildContext context) {
    final texts = Theme.of(context).textTheme;
    final text = AppLocalizations.of(context);
    final name = profile.displayName?.trim() ?? '';
    // Nastaliq letters are much taller than Latin ones: at the theme's line
    // heights the name runs into the line under it.
    final lineHeight = Localizations.localeOf(context).languageCode == 'ur'
        ? AppTheme.urduLineHeight
        : null;
    final provider = switch (profile.linkedProvider) {
      AuthenticationProvider.google => text.profileSignedInGoogle,
      AuthenticationProvider.facebook => text.profileSignedInFacebook,
      null => null,
    };
    return Row(
      children: [
        HaqInitials(name),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name.isEmpty ? text.citizenChoice : isolated(name),
                style: texts.titleMedium!.copyWith(height: lineHeight),
              ),
              if (provider != null)
                Text(
                  provider,
                  style: texts.bodySmall!.copyWith(
                    color: HaqPalette.of(context).mute,
                    height: lineHeight,
                  ),
                ),
            ],
          ),
        ),
        if (onRename case final rename?)
          IconButton(
            tooltip: text.profileChangeName,
            icon: Icon(
              Icons.edit_outlined,
              size: 18,
              color: HaqPalette.of(context).mute,
            ),
            onPressed: rename,
          ),
      ],
    );
  }
}
