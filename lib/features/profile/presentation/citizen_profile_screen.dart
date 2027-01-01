import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/route_access.dart';
import '../../../app/router/signed_in_user.dart';
import '../../../app/widgets/citizen_navigation.dart';
import '../../../app/widgets/city_field.dart';
import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/entry_page.dart';
import '../../../app/widgets/haq_dialog.dart';
import '../../../app/widgets/haq_parts.dart';
import '../../../app/widgets/leave_scope.dart';
import '../../../app/widgets/settings_card.dart';
import '../../../core/text/bidi_isolate.dart';
import '../../../core/theme/haq_icons.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../account/presentation/account_resolution_controller.dart';
import '../../auth/domain/authentication_repository.dart';
import '../../notices/presentation/notices_badge.dart';
import '../../rights/data/question_repository.dart';
import '../../rights/presentation/question_keeper.dart';
import '../domain/citizen_profile.dart';
import 'citizen_profile_controller.dart';

/// "My Profile" (design 16). It opens from the round button at the top of every
/// page and belongs to no tab.
class CitizenProfileScreen extends ConsumerStatefulWidget {
  const CitizenProfileScreen({super.key, this.focusPhone = false});

  /// Opened to add a phone number.
  final bool focusPhone;

  @override
  ConsumerState<CitizenProfileScreen> createState() =>
      _CitizenProfileScreenState();
}

class _CitizenProfileScreenState extends ConsumerState<CitizenProfileScreen> {
  /// The pencil was tapped. The design shows the name and no field for it.
  bool _renaming = false;

  Future<void> _retry(ProfileFailure reason) async {
    if (reason == ProfileFailure.denied) {
      await ref
          .read(accountResolutionProvider.notifier)
          .refreshCurrentAccount();
    }
    if (mounted) ref.invalidate(citizenProfileControllerProvider);
  }

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final state = ref.watch(citizenProfileControllerProvider);
    final owner = ref.watch(citizenOwnerProvider);
    final profile = state is ProfileReady ? state.profile : null;
    final name = profile?.displayName?.trim() ?? '';
    return EntryPage(
      // What takes the place of the form is read from the top.
      key: ValueKey(state is ProfileReady),
      title: text.myProfile,
      head: PageHead(
        sheetAt: 180,
        object: const HeadObject('person', size: 138, top: 72.4, end: 22),
        big: name.isEmpty ? null : isolated(name),
        small: switch (profile?.linkedProvider) {
          AuthenticationProvider.google => text.profileSignedInGoogle,
          AuthenticationProvider.facebook => text.profileSignedInFacebook,
          AuthenticationProvider.phone => text.profileSignedInPhone,
          AuthenticationProvider.email => text.profileSignedInEmail,
          null => null,
        },
      ),
      long: true,
      showBackButton: true,
      chip: HaqChip(text.citizenChoice),
      action: name.isEmpty || _renaming
          ? null
          : IconButton(
              tooltip: text.profileChangeName,
              icon: const Icon(HaqIcons.pencil, size: 22),
              onPressed: () => setState(() => _renaming = true),
            ),
      bottomNavigationBar: const CitizenNavigation(selectedIndex: null),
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
              onPressed: () => _retry(reason),
              child: Text(text.retry),
            ),
            const _Settings(),
          ],
          ProfileReady() => [
            _ProfileForm(
              key: ValueKey(owner),
              ready: state,
              renaming: _renaming,
              focusPhone: widget.focusPhone,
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
      builder: (dialog) => HaqDialog(
        title: Text(text.historyDeleteTitle),
        content: Text(text.historyDeleteWhat),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: Text(MaterialLocalizations.of(dialog).cancelButtonLabel),
          ),
          OutlinedButton(
            style: haqKey(
              dialog,
              kind: KeyKind.quietDanger,
              size: KeySize.medium,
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
  Widget build(BuildContext context, WidgetRef ref) => OutlinedButton(
    style: haqKey(context, kind: KeyKind.quietDanger),
    onPressed: () => _delete(context, ref),
    child: Text(
      AppLocalizations.of(context).historyDelete,
      textAlign: TextAlign.center,
    ),
  );
}

class _ProfileForm extends ConsumerStatefulWidget {
  const _ProfileForm({
    super.key,
    required this.ready,
    required this.renaming,
    required this.focusPhone,
  });
  final ProfileReady ready;

  /// Whether the pencil asked for the field with the name.
  final bool renaming;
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

  /// Without a name there is a field for it from the start.
  late final bool _nameless = (widget.ready.profile.displayName ?? '').isEmpty;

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
    if (!checkForm(_form)) return;
    FocusManager.instance.primaryFocus?.unfocus();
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
    final p = HaqPalette.of(context);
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
          spacing: 11,
          children: [
            if (_nameless || widget.renaming)
              _field(text.profileName, _name, focus: widget.renaming),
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
            const HaqLine(),
            const _Settings(),
            HaqNote(text.profileStored),
            if (message != null)
              Semantics(
                liveRegion: true,
                child: Text(
                  message,
                  style: TextStyle(color: retry ? p.redText : p.green),
                ),
              ),
            if (saving) const LinearProgressIndicator(),
            FilledButton(
              style: haqKey(context, kind: KeyKind.main, size: KeySize.large),
              onPressed: saving ? null : _submit,
              child: Text(
                saving
                    ? text.profileSaving
                    : retry
                    ? text.retry
                    : text.profileSave,
                textAlign: TextAlign.center,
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
        minLines: 1,
        maxLines: longestTyped,
        keyboardType: phone ? TextInputType.phone : TextInputType.text,
        inputFormatters: [noLineBreak],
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
