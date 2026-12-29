import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/route_access.dart';
import '../../../app/router/signed_in_user.dart';
import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/entry_page.dart';
import '../../../app/widgets/feedback_states.dart';
import '../../../app/widgets/haq_parts.dart';
import '../../../app/widgets/leave_scope.dart';
import '../../../core/places/cities.dart';
import '../../../core/text/bidi_isolate.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../lawyer_application/domain/lawyer_application.dart';
import '../data/former_suspensions_repository.dart';
import '../data/supabase_admin_review_repository.dart';
import '../domain/admin_review.dart';
import 'admin_page.dart';
import 'admin_review_controller.dart';
import 'verified_lawyers.dart' show verifiedLawyersProvider;

/// Nothing while the server cannot say.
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
    return EntryPage(
      title: text.adminVerifyTitle,
      gap: 10,
      showBackButton: false,
      leading: TextButton.icon(
        onPressed: () => context.canPop()
            ? LeaveScope.back(context)
            : context.go(adminReviewPath),
        icon: const Icon(Icons.arrow_back, size: 16),
        label: Text(text.adminQueue),
      ),
      chip: item == null
          ? null
          : HaqChip(text.adminPending, tone: HaqTone.gold),
      bottomNavigationBar: const AdminFooter(),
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
            EntryCard(child: Text(text.adminApplicationGone)),
          ],
          final AdminReviewReady ready => [
            if (ready.busy) const LinearProgressIndicator(),
            _Details(item: item!),
            _Review(key: ValueKey(item.id), ready: ready, item: item),
          ],
        },
        const _Decisions(),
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
        .join(' · ');
    String date(DateTime at) =>
        own(DateFormat('d MMM yyyy').format(at.toLocal()));
    Widget fact(String label, String value) => MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: texts.bodySmall!.copyWith(color: p.mute)),
          Text(
            value.isEmpty ? text.adminNotGiven : value,
            style: texts.bodySmall!.copyWith(fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
    final city = item.city?.trim() ?? '';
    final former = ref.watch(_formerSuspensionsProvider).value?[item.id];
    return EntryCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Text(
            item.name?.trim().isNotEmpty == true
                ? item.name!
                : text.adminReviewUnnamed,
            style: texts.titleMedium,
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [
              Expanded(child: fact(text.adminLicenseNo, own(item.license))),
              Expanded(
                child: fact(
                  text.adminCitySpecialty,
                  joined([
                    if (city.isNotEmpty) cityLabel(city, urdu: ur),
                    item.areas(ur: ur).firstOrNull,
                  ]),
                ),
              ),
            ],
          ),
          fact(text.adminEducation, joined([item.education, item.council])),
          Text(
            '${text.adminReviewSubmitted}: ${date(item.submittedAt)}',
            style: texts.bodySmall!.copyWith(color: p.mute),
          ),
          if (item.barCardPath case final path?)
            Material(
              color: p.mint,
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => showDialog<void>(
                  context: context,
                  builder: (_) => _BarCard(path: path),
                ),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 48),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          text.adminBarCard,
                          style: texts.labelMedium!.copyWith(color: p.green),
                        ),
                      ),
                      Text(
                        text.adminView,
                        style: texts.labelMedium!.copyWith(color: p.green),
                      ),
                      const SizedBox(width: 4),
                      Icon(Icons.arrow_forward, size: 16, color: p.green),
                    ],
                  ),
                ),
              ),
            )
          else
            Text(
              text.adminBarCardNone,
              style: texts.bodySmall!.copyWith(color: p.mute),
            ),
          if (former != null)
            Text(
              text.formerSuspension(
                date(former.suspendedAt),
                own(former.council),
                own(former.reason),
              ),
              style: TextStyle(color: p.redInk),
            ),
        ],
      ),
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
    return AlertDialog(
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
        TextButton(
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
      builder: (dialog) => AlertDialog(
        title: Text(text.adminApprove),
        content: Text(text.adminReviewConfirm),
        actions: [
          TextButton(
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
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          Icon(
            done ? Icons.check_rounded : Icons.close_rounded,
            size: 18,
            color: done ? p.green : p.redInk,
          ),
          Expanded(child: Text(label)),
        ],
      ),
    );
    // The box stands where the other lines have their sign.
    Widget tick(String label, bool value, ValueChanged<bool> onChanged) {
      void change(bool? value) => setState(() {
        onChanged(value ?? false);
        _unchecked = false;
      });
      return MergeSemantics(
        child: InkWell(
          onTap: busy ? null : () => change(!value),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Row(
              spacing: 8,
              children: [
                SizedBox.square(
                  dimension: 18,
                  child: Checkbox(
                    value: value,
                    onChanged: busy ? null : change,
                  ),
                ),
                Expanded(child: Text(label)),
              ],
            ),
          ),
        ),
      );
    }

    return UnsavedEntries(
      hasEntries: () => _reason.text.trim().isNotEmpty,
      busy: busy,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          EntryCard(
            title: text.adminDecision,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [
                if (!named) Text(text.adminReviewNameMissing),
                FilledButton(
                  onPressed: busy || !named ? null : _approve,
                  child: Text(text.adminApprove),
                ),
                if (_unchecked)
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      text.adminCheckFirst,
                      style: TextStyle(color: p.redInk),
                    ),
                  ),
                const Divider(),
                TextField(
                  controller: _reason,
                  readOnly: busy,
                  maxLength: 1000,
                  minLines: 1,
                  maxLines: 4,
                  enableIMEPersonalizedLearning: false,
                  onChanged: (_) {
                    if (_reasonMissing) setState(() => _reasonMissing = false);
                  },
                  decoration: InputDecoration(
                    hintText: text.adminRejectHint,
                    hintMaxLines: 2,
                    counterText: '',
                    errorText: _reasonMissing ? text.adminRejectMissing : null,
                    errorMaxLines: 3,
                  ),
                ),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: p.redInk,
                    backgroundColor: p.redLight,
                    side: BorderSide(color: p.redInk.withValues(alpha: .35)),
                  ),
                  onPressed: busy ? null : _reject,
                  child: Text(text.adminReject),
                ),
              ],
            ),
          ),
          EntryCard(
            title: text.adminChecklist,
            // The boxes draw their ripple on it.
            child: Material(
              type: MaterialType.transparency,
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
    return EntryCard(
      title: text.adminDecisions,
      child: ref
          .watch(_decisionsProvider)
          .when(
            loading: () => const LinearProgressIndicator(),
            error: (_, _) => Text(text.notLoaded),
            data: (decisions) => decisions.isEmpty
                ? Text(text.adminDecisionsNone)
                : Column(
                    spacing: 6,
                    children: [
                      for (final decision in decisions)
                        HaqFact(
                          isolated(decision.name ?? text.adminReviewUnnamed),
                          decision.approved
                              ? text.adminApproved
                              : text.adminRejectedBecause(
                                  isolated(decision.reason ?? ''),
                                ),
                        ),
                    ],
                  ),
          ),
    );
  }
}
