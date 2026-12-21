import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/route_access.dart';
import '../../../app/widgets/entry_page.dart';
import '../../discovery/presentation/lawyer_directory_provider.dart';
import '../data/citizen_history_repository.dart';

final citizenHistoryProvider = FutureProvider.autoDispose
    .family<CitizenHistory, String>((ref, owner) {
      if (ref.watch(directoryOwnerProvider) != owner) {
        throw StateError('Account unavailable');
      }
      return ref.watch(citizenHistoryRepositoryProvider).load(owner);
    }, retry: (_, _) => null);

class CitizenHistoryScreen extends ConsumerWidget {
  const CitizenHistoryScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final owner = ref.watch(directoryOwnerProvider);
    if (owner == null) return const SizedBox.shrink();
    final state = ref.watch(citizenHistoryProvider(owner));
    final ur = Localizations.localeOf(context).languageCode == 'ur';
    String t(String en, String urdu) => ur ? urdu : en;
    Widget section(String title, List<CitizenHistoryItem> items) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        if (items.isEmpty)
          Text(t('Nothing here yet.', 'ابھی کوئی اندراج نہیں۔')),
        for (final item in items)
          EntryCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.title),
                if (item.status.isNotEmpty) Text(item.status),
                if (item.hearingAt != null)
                  Text('${t('Hearing', 'سماعت')}: ${item.hearingAt}'),
                if (item.withdrawn)
                  Text(
                    t(
                      'Future sharing withdrawn',
                      'آئندہ شیئرنگ واپس لے لی گئی',
                    ),
                  ),
                for (final update in item.updates)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(update),
                  ),
              ],
            ),
          ),
      ],
    );
    return EntryPage(
      title: t('History & Case', 'تاریخ اور مقدمہ'),
      compactHeader: true,
      children: [
        if (state.isLoading) const LinearProgressIndicator(),
        if (state.hasError) ...[
          Text(t('Unable to load history.', 'تاریخ لوڈ نہیں ہو سکی۔')),
          TextButton(
            onPressed: () => ref.invalidate(citizenHistoryProvider(owner)),
            child: Text(t('Retry', 'دوبارہ کوشش کریں')),
          ),
        ],
        if (state.value != null && !state.isLoading && !state.hasError) ...[
          section(t('Questions', 'سوالات'), state.value!.questions),
          section(t('Requests', 'درخواستیں'), state.value!.requests),
          section(t('Shared cases', 'شیئر شدہ مقدمات'), state.value!.cases),
        ],
        TextButton(
          onPressed: () => context.go(lawyerDirectoryPath),
          child: Text(t('Lawyers', 'وکلاء')),
        ),
      ],
    );
  }
}
