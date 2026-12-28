import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/ids/new_id.dart';
import '../../../core/network/request_limit.dart';
import '../../../core/supabase/server_refusal.dart';
import '../../../core/supabase/supabase_client_provider.dart';
import '../domain/asked_question.dart';

final questionRepositoryProvider = Provider<QuestionRepository>(
  (ref) => SupabaseQuestionRepository(() => ref.read(supabaseClientProvider)),
);

/// Keeps a copy on the phone, together with the questions that still wait for
/// the internet.
final class SupabaseQuestionRepository implements QuestionRepository {
  SupabaseQuestionRepository(this._client, [this._preferences]);
  final SupabaseClient Function() _client;
  final SharedPreferencesAsync? _preferences;
  static const _key = 'haqsathi.questions.v1';

  SharedPreferencesAsync get _phone => _preferences ?? SharedPreferencesAsync();

  Future<void> _last = Future.value();

  /// One after the other, so that none overwrites the copy of another.
  Future<T> _inTurn<T>(Future<T> Function() task) {
    final result = _last.then((_) => task());
    _last = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  @override
  Future<void> save(
    String owner,
    String text,
    List<String> articles, {
    required DateTime askedAt,
  }) => _inTurn(() async {
    final question = AskedQuestion(
      id: newId(),
      text: text.trim(),
      articles: List.unmodifiable(articles),
      askedAt: askedAt,
      waits: true,
    );
    final kept = [
      question,
      ...await _kept(owner) ?? const <AskedQuestion>[],
    ].take(keptQuestions).toList();
    await _keep(owner, kept);
    await _send(owner, kept);
  });

  @override
  Future<List<AskedQuestion>> load(String owner) => _inTurn(() async {
    final copy = await _kept(owner);
    final kept = await _send(owner, copy ?? const []);
    try {
      final session = _session(owner);
      final rows = await _client()
          .from('question_history')
          .select('id,question,matched_article_nos,created_at')
          .eq('citizen_id', owner)
          .order('created_at', ascending: false)
          .limit(keptQuestions)
          .setHeader('Authorization', 'Bearer ${session.accessToken}')
          .retry(enabled: false, requestTimeout: requestLimit);
      _session(owner);
      final questions = [
        ...kept.where((question) => question.waits),
        for (final row in rows)
          AskedQuestion(
            id: row['id'] as String,
            text: row['question'] as String,
            articles: [
              for (final number in row['matched_article_nos'] as List)
                number as String,
            ],
            askedAt: DateTime.parse(row['created_at'] as String),
          ),
      ].take(keptQuestions).toList();
      await _keep(owner, questions);
      return questions;
    } catch (_) {
      if (copy == null) rethrow;
      return kept;
    }
  });

  @override
  Future<void> sendWaiting(String owner) => _inTurn(() async {
    await _send(owner, await _kept(owner) ?? const []);
  });

  @override
  Future<void> deleteAll(String owner) => _inTurn(() async {
    final session = _session(owner);
    await _client()
        .from('question_history')
        .delete()
        .eq('citizen_id', owner)
        .setHeader('Authorization', 'Bearer ${session.accessToken}')
        .retry(enabled: false, requestTimeout: requestLimit);
    await _phone.remove(_key);
  });

  @override
  Future<String?> ownerOnPhone() async => (await _copy())?.owner;

  @override
  Future<void> forgetOnPhone() => _inTurn(() => _phone.remove(_key));

  Session _session(String owner) {
    final session = _client().auth.currentSession;
    if (session == null || session.isExpired || session.user.id != owner) {
      throw StateError('Session unavailable');
    }
    return session;
  }

  /// Sends the waiting ones of [questions], the oldest first, and answers what
  /// is kept after it. One without an answer waits on, with those after it.
  Future<List<AskedQuestion>> _send(
    String owner,
    List<AskedQuestion> questions,
  ) async {
    final kept = [...questions];
    for (final question in questions.reversed) {
      if (!question.waits) continue;
      final at = kept.indexOf(question);
      try {
        final session = _session(owner);
        await _client()
            .from('question_history')
            .insert({
              'id': question.id,
              'citizen_id': owner,
              'question': question.text,
              'matched_article_nos': question.articles,
              'created_at': question.askedAt.toUtc().toIso8601String(),
            })
            .setHeader('Authorization', 'Bearer ${session.accessToken}')
            .retry(enabled: false, requestTimeout: requestLimit);
        kept[at] = question.sent();
      } on PostgrestException catch (error) {
        if (error.code == '23505') {
          // An earlier try had arrived.
          kept[at] = question.sent();
        } else if (!serverRefused(error) || error.code == 'PT429') {
          break;
        } else {
          kept.removeAt(at);
        }
      } catch (_) {
        break;
      }
      await _keep(owner, kept);
    }
    return kept;
  }

  Future<({String owner, List<AskedQuestion> questions})?> _copy() async {
    try {
      final raw = await _phone.getString(_key);
      if (raw == null) return null;
      final data = jsonDecode(raw) as Map<String, dynamic>;
      return (
        owner: data['owner'] as String,
        questions: [
          for (final item in data['questions'] as List)
            if (item as Map<String, dynamic> case final question)
              AskedQuestion(
                id: question['id'] as String,
                text: question['text'] as String,
                articles: (question['articles'] as List).cast<String>(),
                askedAt: DateTime.parse(question['askedAt'] as String),
                waits: question['waits'] as bool,
              ),
        ],
      );
    } catch (_) {
      return null;
    }
  }

  /// The questions of [owner] on this phone, or null when there is no copy.
  Future<List<AskedQuestion>?> _kept(String owner) async {
    final copy = await _copy();
    return copy?.owner == owner ? copy!.questions : null;
  }

  Future<void> _keep(String owner, List<AskedQuestion> questions) async {
    try {
      await _phone.setString(
        _key,
        jsonEncode({
          'owner': owner,
          'questions': [
            for (final question in questions)
              {
                'id': question.id,
                'text': question.text,
                'articles': question.articles,
                'askedAt': question.askedAt.toUtc().toIso8601String(),
                'waits': question.waits,
              },
          ],
        }),
      );
    } catch (_) {
      // The phone cannot store anything now. The question is still sent.
    }
  }
}
