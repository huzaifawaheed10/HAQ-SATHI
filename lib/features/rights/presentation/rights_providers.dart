import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/settings/app_settings.dart';
import '../../../core/supabase/supabase_client_provider.dart';
import '../../auth/domain/session.dart';
import '../../auth/presentation/session_providers.dart';
import '../data/legal_content_repository.dart';
import '../data/supabase_question_history_repository.dart';
import '../domain/article_matcher.dart';
import '../domain/legal_content.dart';
import '../domain/question_history.dart';

final legalContentRepositoryProvider = Provider<LegalContentRepository>(
  (ref) => CachedLegalContentRepository(
    ref.watch(supabaseClientProvider),
    ref.watch(sharedPreferencesProvider),
  ),
);

/// Content plus whether the last download attempt failed.
typedef ContentState = ({LegalContent content, bool offline});

final legalContentProvider =
    AsyncNotifierProvider<LegalContentController, ContentState>(
      LegalContentController.new,
    );

class LegalContentController extends AsyncNotifier<ContentState> {
  @override
  Future<ContentState> build() async {
    final content = await ref.watch(legalContentRepositoryProvider).stored();
    // Show stored content at once, then look for newer published content.
    Future.microtask(refresh);
    return (content: content, offline: false);
  }

  Future<void> refresh() async {
    final repository = ref.read(legalContentRepositoryProvider);
    final previous = await future;
    try {
      final content = await repository.refresh();
      if (ref.mounted) state = AsyncData((content: content, offline: false));
    } catch (_) {
      if (ref.mounted) {
        state = AsyncData((content: previous.content, offline: true));
      }
    }
  }
}

final questionHistoryRepositoryProvider = Provider<QuestionHistoryRepository>(
  (ref) => SupabaseQuestionHistoryRepository(ref.watch(supabaseClientProvider)),
);

final questionHistoryProvider = FutureProvider.autoDispose<List<SavedQuestion>>(
  (ref) async {
    if (ref.watch(userIdProvider) == null) return const [];
    return ref.watch(questionHistoryRepositoryProvider).list();
  },
);

/// The current question on the Rights tab.
final class RightsSearch {
  const RightsSearch({
    required this.question,
    required this.results,
    this.notSaved = false,
  });

  final String question;
  final List<Article> results;
  final bool notSaved;
}

final rightsSearchProvider =
    NotifierProvider<RightsSearchController, RightsSearch?>(
      RightsSearchController.new,
    );

class RightsSearchController extends Notifier<RightsSearch?> {
  @override
  RightsSearch? build() {
    ref.watch(userIdProvider);
    return null;
  }

  Future<void> ask(String question) async {
    final text = question.trim();
    if (text.isEmpty) return;
    final content = (await ref.read(legalContentProvider.future)).content;
    final results = matchArticles(text, content.articles);
    state = RightsSearch(question: text, results: results);

    final session = ref.read(sessionProvider).value;
    final status = session?.status;
    if (session == null ||
        status?.role != AccountRole.citizen ||
        status?.hasCurrentConsent != true) {
      return;
    }
    try {
      await ref.read(questionHistoryRepositoryProvider).save(
        session.user.id,
        text,
        [for (final article in results) article.number],
      );
      if (ref.mounted) ref.invalidate(questionHistoryProvider);
    } catch (_) {
      if (ref.mounted && state?.question == text) {
        state = RightsSearch(question: text, results: results, notSaved: true);
      }
    }
  }

  void clear() => state = null;
}
