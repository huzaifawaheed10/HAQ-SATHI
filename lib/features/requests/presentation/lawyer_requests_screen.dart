import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n_context.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/haq_widgets.dart';
import '../../cases/presentation/case_widgets.dart';
import '../../discovery/presentation/lawyer_widgets.dart';
import '../../notifications/presentation/notification_bell.dart';
import '../../profile/presentation/profile_providers.dart';
import '../domain/consultation.dart';
import 'consultation_widgets.dart';
import 'request_providers.dart';

class LawyerRequestsScreen extends ConsumerStatefulWidget {
  const LawyerRequestsScreen({super.key});

  @override
  ConsumerState<LawyerRequestsScreen> createState() =>
      _LawyerRequestsScreenState();
}

class _LawyerRequestsScreenState extends ConsumerState<LawyerRequestsScreen> {
  ConsultationStatus _tab = ConsultationStatus.sent;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final requests = ref.watch(consultationsProvider);
    int count(ConsultationStatus status) =>
        requests.value?.where((item) => item.status == status).length ?? 0;
    return HaqScaffold(
      titleWidget: const BrandTitle(),
      scene: HeaderScene.islamia,
      actions: [
        Pill(l.verifiedAdvocate, round: true),
        const NotificationBell(),
      ],
      onRefresh: () async {
        ref.invalidate(consultationsProvider);
        ref.invalidate(myLawyerProfileProvider);
      },
      children: [
        const NextHearingBanner(),
        const AvailabilityCard(),
        ChoiceChips(
          tabs: true,
          options: {
            ConsultationStatus.sent:
                '${l.tabNew} (${count(ConsultationStatus.sent)})',
            ConsultationStatus.accepted:
                '${l.statusAccepted} (${count(ConsultationStatus.accepted)})',
            ConsultationStatus.declined:
                '${l.statusDeclined} (${count(ConsultationStatus.declined)})',
          },
          selected: {_tab},
          onSelected: (value) => setState(() => _tab = value),
        ),
        AsyncView(
          value: requests,
          onRetry: () => ref.invalidate(consultationsProvider),
          builder: (items) {
            final shown = [
              for (final item in items)
                if (item.iAmLawyer && item.status == _tab) item,
            ];
            if (shown.isEmpty) {
              return MessageState(
                icon: LucideIcons.inbox,
                title: l.noRequests,
                message: l.noRequestsBody,
                action: OutlinedButton(
                  onPressed: () => context.go('/lawyer/profile'),
                  child: Text(l.completeProfile),
                ),
              );
            }
            return Column(
              spacing: 12,
              children: [for (final item in shown) _RequestCard(item)],
            );
          },
        ),
      ],
    );
  }
}

class AvailabilityCard extends ConsumerWidget {
  const AvailabilityCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final profile = ref.watch(myLawyerProfileProvider);
    return AsyncView(
      value: profile,
      onRetry: () => ref.invalidate(myLawyerProfileProvider),
      builder: (lawyer) {
        if (lawyer == null) return const SizedBox.shrink();
        Future<void> change({bool? available, bool? free}) =>
            runAction(context, () async {
              await ref
                  .read(profileRepositoryProvider)
                  .setAvailability(
                    lawyer.id,
                    available: available ?? lawyer.available,
                    takesFreeCases: free ?? lawyer.takesFreeCases,
                  );
              ref.invalidate(myLawyerProfileProvider);
            });
        return HaqCard.column(
          children: [
            Text(lawyer.name, style: context.text.titleSmall),
            Text(
              lawyerSubtitle(context, lawyer),
              style: context.text.bodySmall,
            ),
            const Divider(),
            SwitchRow(
              label: l.availableForRequests,
              value: lawyer.available,
              onChanged: (value) => change(available: value),
            ),
            SwitchRow(
              label: l.takeFreeCases,
              value: lawyer.takesFreeCases,
              onChanged: (value) => change(free: value),
            ),
          ],
        );
      },
    );
  }
}

class _RequestCard extends ConsumerWidget {
  const _RequestCard(this.request);

  final Consultation request;

  Future<void> _accept(BuildContext context, WidgetRef ref) async {
    final l = context.l10n;
    final phone = ref.read(myContactsProvider).value?.phone;
    var share = false;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(l.acceptRequest, style: context.text.titleMedium),
          content: SingleChildScrollView(
            child: SwitchRow(
              label: l.shareMyPhoneWith(request.counterpartName),
              subtitle: phone ?? l.addPhoneFirst,
              value: share,
              onChanged: phone == null
                  ? null
                  : (value) => setState(() => share = value),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(l.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(l.accept),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true) return;
    await ref
        .read(consultationRepositoryProvider)
        .decide(request.id, accept: true, sharePhone: share);
    ref.invalidate(consultationsProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    // Loaded before the accept dialog needs it.
    ref.watch(myContactsProvider);
    return HaqCard.column(
      children: [
        Row(
          spacing: 8,
          children: [
            Expanded(
              child: Text(
                request.counterpartName.isEmpty
                    ? l.unnamedCitizen
                    : request.counterpartName,
                style: context.text.titleSmall,
              ),
            ),
            Text(
              context.dateTime(request.createdAt),
              style: context.text.bodySmall,
            ),
          ],
        ),
        Pill(
          purposeLabel(context, request.purpose),
          tone: request.purpose == ConsultationPurpose.emergency
              ? PillTone.urgent
              : PillTone.gold,
        ),
        Text(request.description),
        if (request.articleNumbers.isNotEmpty)
          PillWrap(request.articleNumbers.map(l.articleShort)),
        if (request.status == ConsultationStatus.sent)
          Row(
            spacing: 8,
            children: [
              Expanded(
                child: ActionButton(
                  l.accept,
                  onPressed: () => _accept(context, ref),
                ),
              ),
              Expanded(
                child: ActionButton(
                  l.decline,
                  tone: ActionTone.soft,
                  onPressed: () async {
                    final confirmed = await confirmDialog(
                      context,
                      title: l.decline,
                      message: l.declineConfirm,
                      confirmLabel: l.decline,
                    );
                    if (!confirmed) return;
                    await ref
                        .read(consultationRepositoryProvider)
                        .decide(request.id, accept: false, sharePhone: false);
                    ref.invalidate(consultationsProvider);
                  },
                ),
              ),
            ],
          ),
        if (request.status == ConsultationStatus.accepted) ...[
          ContactActions(request),
          ActionButton(
            l.createCase,
            tone: ActionTone.outline,
            onPressed: () async =>
                context.push('/lawyer/cases/new?request=${request.id}'),
          ),
        ],
      ],
    );
  }
}
