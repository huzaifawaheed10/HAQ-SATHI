import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n_context.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/haq_widgets.dart';
import '../../auth/presentation/account_state_screens.dart';
import '../../auth/presentation/session_providers.dart';
import '../../cases/domain/legal_case.dart';
import '../../cases/presentation/case_providers.dart';
import '../../cases/presentation/case_widgets.dart';
import '../../notifications/presentation/notification_bell.dart';
import '../../rights/domain/question_history.dart';
import '../../rights/presentation/rights_providers.dart';
import '../domain/consultation.dart';
import 'consultation_widgets.dart';
import 'request_providers.dart';

class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final settings = IconButton(
      tooltip: l.profileSettings,
      onPressed: () => context.push('/profile'),
      icon: const Icon(LucideIcons.settings),
    );
    if (ref.watch(userIdProvider) == null) {
      return HaqScaffold(
        title: l.history,
        scene: HeaderScene.khyber,
        actions: [settings],
        centered: true,
        children: const [SignInPrompt()],
      );
    }
    final now = DateTime.now();
    final shared = ref.watch(sharedCasesProvider);
    final upcoming = [
      for (final item in shared.value ?? const <SharedCase>[])
        if (item.hearingAt?.isAfter(now) ?? false) item,
    ]..sort((a, b) => a.hearingAt!.compareTo(b.hearingAt!));
    return HaqScaffold(
      title: l.historyTitle,
      scene: HeaderScene.khyber,
      actions: [const NotificationBell(), settings],
      onRefresh: () async {
        ref.invalidate(sharedCasesProvider);
        ref.invalidate(consultationsProvider);
        ref.invalidate(questionHistoryProvider);
      },
      children: [
        if (upcoming.isNotEmpty)
          HaqCard.column(
            title: l.upcomingDates,
            children: [
              for (final item in upcoming.take(5))
                KeyValueRow(context.dateTime(item.hearingAt!), item.title),
            ],
          ),
        AsyncView(
          value: shared,
          onRetry: () => ref.invalidate(sharedCasesProvider),
          builder: (cases) => Column(
            spacing: 12,
            children: [for (final item in cases) SharedCaseCard(item)],
          ),
        ),
        Text(l.myRequests, style: context.text.titleSmall),
        AsyncView(
          value: ref.watch(consultationsProvider),
          onRetry: () => ref.invalidate(consultationsProvider),
          builder: (requests) => requests.isEmpty
              ? InfoNote(l.noRequestsCitizen)
              : Column(
                  spacing: 12,
                  children: [
                    for (final request in requests) _SentRequest(request),
                  ],
                ),
        ),
        Text(l.savedQuestions, style: context.text.titleSmall),
        AsyncView(
          value: ref.watch(questionHistoryProvider),
          onRetry: () => ref.invalidate(questionHistoryProvider),
          builder: (questions) => questions.isEmpty
              ? InfoNote(l.noQuestions)
              : Column(
                  spacing: 12,
                  children: [
                    for (final question in questions) _QuestionCard(question),
                  ],
                ),
        ),
        InfoNote(l.documentsNote),
      ],
    );
  }
}

class _SentRequest extends StatelessWidget {
  const _SentRequest(this.request);

  final Consultation request;

  @override
  Widget build(BuildContext context) => HaqCard.column(
    children: [
      Row(
        spacing: 8,
        children: [
          Expanded(
            child: Text(
              request.counterpartName,
              style: context.text.titleSmall,
            ),
          ),
          StatusPill(request.status),
        ],
      ),
      Text(
        '${purposeLabel(context, request.purpose)} · '
        '${context.date(request.createdAt)}',
        style: context.text.bodySmall,
      ),
      Text(request.description, maxLines: 4, overflow: TextOverflow.ellipsis),
      if (request.status == ConsultationStatus.accepted)
        ContactActions(request)
      else if (request.status == ConsultationStatus.sent &&
          request.myPhoneShared)
        WithdrawPhoneButton(request),
    ],
  );
}

class _QuestionCard extends ConsumerWidget {
  const _QuestionCard(this.question);

  final SavedQuestion question;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    return HaqCard.column(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                context.date(question.askedAt),
                style: context.text.bodySmall,
              ),
            ),
            IconButton(
              tooltip: l.delete,
              icon: const Icon(LucideIcons.trash2),
              onPressed: () async {
                final confirmed = await confirmDialog(
                  context,
                  title: l.delete,
                  message: l.deleteQuestion,
                  confirmLabel: l.delete,
                  danger: true,
                );
                if (!confirmed || !context.mounted) return;
                await runAction(context, () async {
                  await ref
                      .read(questionHistoryRepositoryProvider)
                      .delete(question.id);
                  ref.invalidate(questionHistoryProvider);
                });
              },
            ),
          ],
        ),
        Text(question.question, style: context.text.labelLarge),
        Wrap(
          spacing: 8,
          children: [
            for (final number in question.articleNumbers)
              ActionChip(
                label: Text(l.articleShort(number)),
                onPressed: () => context.push('/article/$number'),
              ),
          ],
        ),
      ],
    );
  }
}
