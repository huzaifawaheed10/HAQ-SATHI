import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/route_access.dart';
import '../../../app/router/signed_in_user.dart';
import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/entry_page.dart';
import '../../../app/widgets/feedback_states.dart';
import '../../../app/widgets/haq_dialog.dart';
import '../../../app/widgets/haq_parts.dart';
import '../../../app/widgets/leave_scope.dart';
import '../../../core/places/cities.dart';
import '../../../core/text/bidi_isolate.dart';
import '../../../core/text/mid_dot.dart';
import '../../../core/theme/haq_icons.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../lawyer_application/domain/lawyer_application.dart';
import '../data/former_suspensions_repository.dart';
import '../data/supabase_admin_review_repository.dart';
import '../domain/admin_review.dart';
import 'admin_overview_screen.dart' show pendingLawyerCountProvider;
import 'admin_page.dart';
import 'admin_review_controller.dart';
import 'verified_lawyers.dart' show verifiedLawyersProvider;

/// By the id of the applicant.
final _formerSuspensionsProvider =
    FutureProvider.autoDispose<Map<String, FormerSuspension>>((ref) async {
      final owner = ref.watch(adminOwnerProvider);
      if (owner == null) return const {};
      return ref.watch(formerSuspensionsRepositoryProvider).load(owner);
    }, retry: (_, _) => null);

final _decisionsProvider = FutureProvider.autoDispose<List<PastDecision>>((
  ref,
) async {
  final owner = ref.watch(adminOwnerProvider);
  if (owner == null) throw StateError('Session unavailable');
  return ref.watch(adminReviewRepositoryProvider).decisions(owner);
}, retry: (_, _) => null);

/// S12 License Review: one application, opened from the Lawyers tab.
class AdminApplicationScreen extends ConsumerWidget {
  const AdminApplicationScreen({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = AppLocalizations.of(context);
    final state = ref.watch(adminReviewControllerProvider);
    final item = switch (state) {
      AdminReviewReady(:final items) =>
        items.where((item) => item.id == id).firstOrNull,
      _ => null,
    };
    final name = item?.name?.trim() ?? '';
    return EntryPage(
      title: text.adminVerifyTitle,
      head: PageHead(
        scene: HeadScene.khyber,
        titleSize: 20,
        sheetAt: 177,
        object: const HeadObject('bar_card', size: 151, top: 58),
        bigSize: 23,
        big: item == null
            ? null
            : name.isEmpty
            ? text.adminReviewUnnamed
            : name,
        small: item?.license,
      ),
      long: true,
      leading: TextButton.icon(
        style: TextButton.styleFrom(
          foregroundColor: Colors.white,
          padding: const EdgeInsetsDirectional.only(start: 8, end: 12),
          textStyle: Theme.of(context).textTheme.bodyMedium!
              .copyWith(fontWeight: FontWeight.w600)
              .apply(fontSizeDelta: -.5),
        ),
        onPressed: () => context.canPop()
            ? LeaveScope.back(context)
            : context.go(adminReviewPath),
        icon: const Icon(HaqIcons.back, size: 20),
        label: Text(text.adminQueue),
      ),
      chip: item == null ? null : HaqChip(text.adminPending),
      bottomNavigationBar: const AdminNavigation(AdminTab.lawyers),
      children: [
        ...switch (state) {
          AdminReviewLoading() => [
            const LinearProgressIndicator(),
            Text(text.adminReviewLoading),
          ],
          AdminReviewFailure(:final uncertain) => [
            HaqActionNotice(
              message: uncertain
                  ? text.adminReviewUncertain
                  : text.adminReviewError,
              actionLabel: text.retry,
              onAction: () =>
                  ref.read(adminReviewControllerProvider.notifier).retry(),
            ),
          ],
          AdminReviewReady() when item == null => [
            Text(text.adminApplicationGone),
          ],
          final AdminReviewReady ready => [
            if (ready.busy) const LinearProgressIndicator(),
            _Details(item: item!),
            _Review(key: ValueKey(item.id), ready: ready, item: item),
          ],
        },
        const _Decisions(),
        const AdminFooter(),
      ],
    );
  }
}

class _Details extends ConsumerWidget {
  const _Details({required this.item});
  final PendingApplication item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = AppLocalizations.of(context);
    final texts = Theme.of(context).textTheme;
    final p = HaqPalette.of(context);
    final ur = isUrduContext(context);
    // What the applicant entered, in its own order after an Urdu label.
    String own(String value) => ur ? isolated(value) : value;
    String joined(List<String?> parts) => parts
        .map((part) => part?.trim() ?? '')
        .where((part) => part.isNotEmpty)
        .map(own)
        .join(midDot);
    String date(DateTime at) =>
        own(DateFormat('d MMM yyyy').format(at.toLocal()));
    Widget fact(String label, String value) =>
        HaqFact(label, value.isEmpty ? text.adminNotGiven : value);
    final city = item.city?.trim() ?? '';
    final suspensions = ref.watch(_formerSuspensionsProvider);
    final former = suspensions.value?[item.id];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 11,
      children: [
        HaqRows([
          fact(text.adminLicenseNo, own(item.license)),
          fact(
            text.adminCitySpecialty,
            joined([
              if (city.isNotEmpty) cityLabel(city, urdu: ur),
              item.areas(ur: ur).firstOrNull,
            ]),
          ),
          fact(text.adminEducation, joined([item.education, item.council])),
          fact(text.adminReviewSubmitted, date(item.submittedAt)),
        ]),
        Row(
          spacing: 12,
          children: [
            Icon(HaqIcons.card, size: 26, color: p.green),
            Expanded(
              child: Text(
                item.barCardPath == null
                    ? text.adminBarCardNone
                    : text.adminBarCard,
                style: texts.bodyMedium!.copyWith(fontWeight: FontWeight.w600),
              ),
            ),
            if (item.barCardPath case final path?)
              HaqSmallButton(
                text.adminView,
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (_) => _BarCard(path: path),
                ),
              ),
          ],
        ),
        if (former != null)
          Text(
            text.formerSuspension(
              date(former.suspendedAt),
              own(former.council),
              own(former.reason),
            ),
            style: TextStyle(color: p.redText),
          )
        // Nobody should approve an applicant without knowing that this is open.
        else if (suspensions.hasError && !suspensions.isLoading)
          HaqActionNotice(
            message: text.formerSuspensionUnknown,
            actionLabel: text.retry,
            onAction: () => ref.invalidate(_formerSuspensionsProvider),
          ),
      ],
    );
  }
}

/// The photo, read from the private storage only while it is open.
class _BarCard extends ConsumerStatefulWidget {
  const _BarCard({required this.path});
  final String path;

  @override
  ConsumerState<_BarCard> createState() => _BarCardState();
}

class _BarCardState extends ConsumerState<_BarCard> {
  late final _photo = () async {
    final admin = ref.read(signedInUserProvider);
    if (admin == null) throw StateError('Session unavailable');
    return ref.read(adminReviewRepositoryProvider).barCard(admin, widget.path);
  }();

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    return HaqDialog(
      // The picture is made larger and moved with two fingers.
      scrollable: false,
      title: Text(text.adminBarCard),
      content: SizedBox(
        width: double.maxFinite,
        child: FutureBuilder(
          future: _photo,
          builder: (_, photo) => photo.hasError
              ? Text(text.adminBarCardFailed)
              : !photo.hasData
              ? const LinearProgressIndicator()
              : InteractiveViewer(
                  child: Image.memory(
                    photo.data!,
                    semanticLabel: text.adminBarCard,
                    errorBuilder: (_, _, _) => Text(text.adminBarCardFailed),
                  ),
                ),
        ),
      ),
      actions: [
        OutlinedButton(
          onPressed: () => Navigator.pop(context),
          child: Text(MaterialLocalizations.of(context).closeButtonLabel),
        ),
      ],
    );
  }
}

/// The decision and the checklist. Nothing can be approved before the
/// administrator has looked at what the app cannot check itself.
class _Review extends ConsumerStatefulWidget {
  const _Review({super.key, required this.ready, required this.item});
  final AdminReviewReady ready;
  final PendingApplication item;

  @override
  ConsumerState<_Review> createState() => _ReviewState();
}

class _ReviewState extends ConsumerState<_Review> {
  /// What was entered for a rejection that failed.
  late final _reason = TextEditingController(
    text: ref
        .read(adminReviewControllerProvider.notifier)
        .unsentReason(widget.item),
  );
  bool _council = false;
  bool _city = false;
  bool _unchecked = false;
  bool _reasonMissing = false;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _decide({required bool approve}) async {
    final text = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final scope = ProviderScope.containerOf(context, listen: false);
    await ref
        .read(adminReviewControllerProvider.notifier)
        .decide(
          widget.ready,
          widget.item,
          approve: approve,
          reason: approve ? null : _reason.text,
        );
    // This card is gone by now; the page may still be open.
    if (!navigator.mounted) return;
    final after = scope.read(adminReviewControllerProvider);
    if (after is! AdminReviewReady ||
        after.items.any((item) => item.id == widget.item.id)) {
      return;
    }
    // The number on the bell.
    scope.invalidate(pendingLawyerCountProvider);
    // The lawyer now belongs in the list of verified ones.
    if (approve) scope.invalidate(verifiedLawyersProvider);
    messenger.showSnackBar(
      SnackBar(
        content: Text(approve ? text.adminNowApproved : text.adminNowRejected),
      ),
    );
    if (navigator.canPop()) navigator.pop();
  }

  Future<void> _approve() async {
    if (!_council || !_city) return setState(() => _unchecked = true);
    final text = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => HaqDialog(
        title: Text(text.adminApprove),
        content: Text(text.adminReviewConfirm),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: Text(text.adminApprove),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) await _decide(approve: true);
  }

  Future<void> _reject() async {
    if (_reason.text.trim().isEmpty) {
      return setState(() => _reasonMissing = true);
    }
    FocusManager.instance.primaryFocus?.unfocus();
    await _decide(approve: false);
  }

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final p = HaqPalette.of(context);
    final item = widget.item;
    final busy = widget.ready.busy;
    final named = validFullName(item.name ?? '');
    Widget known(String label, bool done) => Semantics(
      checked: done,
      child: ConstrainedBox(
        // As high as the rows that can be tapped.
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(
          spacing: 12,
          children: [
            if (done)
              const HaqCheck(value: true)
            else
              Icon(HaqIcons.close, size: 28, color: p.redText),
            Expanded(
              child: Text(
                label,
                style: Theme.of(context).textTheme.bodyLarge!
                    .copyWith(fontWeight: FontWeight.w400),
              ),
            ),
          ],
        ),
      ),
    );
    Widget tick(String label, bool value, ValueChanged<bool> onChanged) =>
        HaqCheckRow(
          label: label,
          value: value,
          onChanged: busy
              ? null
              : (value) => setState(() {
                  onChanged(value);
                  _unchecked = false;
                }),
        );

    return UnsavedEntries(
      hasEntries: () => _reason.text.trim().isNotEmpty,
      busy: busy,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 13,
        children: [
          HaqSection(
            title: text.adminChecklist,
            gap: 4,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                known(text.adminCheckLicense, item.license.trim().isNotEmpty),
                tick(text.adminCheckCouncil, _council, (on) => _council = on),
                tick(text.adminCheckCity, _city, (on) => _city = on),
                known(
                  text.adminCheckEducation,
                  item.education?.trim().isNotEmpty ?? false,
                ),
              ],
            ),
          ),
          HaqSection(
            title: text.adminDecision,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 13,
              children: [
                if (!named) Text(text.adminReviewNameMissing),
                if (_unchecked)
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      text.adminCheckFirst,
                      style: TextStyle(color: p.redText),
                    ),
                  ),
                FilledButton.icon(
                  style: haqKey(
                    context,
                    kind: KeyKind.main,
                    size: KeySize.large,
                  ),
                  onPressed: busy || !named ? null : _approve,
                  icon: const Icon(HaqIcons.check),
                  label: Text(text.adminApprove, textAlign: TextAlign.center),
                ),
                LabeledField(
                  label: text.adminRejectLabel,
                  child: TextField(
                    controller: _reason,
                    readOnly: busy,
                    maxLength: 1000,
                    minLines: 1,
                    maxLines: 4,
                    enableIMEPersonalizedLearning: false,
                    onChanged: (_) {
                      if (!_reasonMissing) return;
                      setState(() => _reasonMissing = false);
                    },
                    decoration: InputDecoration(
                      hintText: text.adminRejectHint,
                      counterText: '',
                      errorText: _reasonMissing
                          ? text.adminRejectMissing
                          : null,
                    ),
                  ),
                ),
                OutlinedButton(
                  style: haqKey(context, kind: KeyKind.quietDanger),
                  onPressed: busy ? null : _reject,
                  child: Text(text.adminReject),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Decisions extends ConsumerWidget {
  const _Decisions();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = AppLocalizations.of(context);
    // Another application was decided.
    ref.listen(adminReviewControllerProvider, (_, state) {
      if (state is AdminReviewReady && !state.busy) {
        ref.invalidate(_decisionsProvider);
      }
    });
    return HaqSection(
      title: text.adminDecisions,
      gap: 2,
      child: ref
          .watch(_decisionsProvider)
          .when(
            loading: () => const LinearProgressIndicator(),
            error: (_, _) => Text(text.notLoaded),
            data: (decisions) => decisions.isEmpty
                ? Text(text.adminDecisionsNone)
                : HaqRows([
                    for (final decision in decisions)
                      HaqFact(
                        isolated(decision.name ?? text.adminReviewUnnamed),
                        decision.approved
                            ? text.adminApproved
                            : text.adminRejectedBecause(
                                isolated(decision.reason ?? ''),
                              ),
                      ),
                  ]),
          ),
    );
  }
}
