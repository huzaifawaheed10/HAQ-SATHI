import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:haqsathi/features/admin/data/supabase_admin_content_repository.dart';
import 'package:haqsathi/features/admin/domain/admin_content.dart';
import 'package:haqsathi/features/emergency/data/helpline_repository.dart';
import 'package:haqsathi/features/emergency/domain/helpline.dart';
import 'package:haqsathi/features/rights/data/article_review_repository.dart';
import 'package:haqsathi/features/rights/domain/article_review.dart';

/// The helplines and reviews of a server that the administrator changes.
final class FakeAdminContent implements AdminContentRepository {
  List<Helpline> helplines = [...bundledHelplines];
  List<ArticleReview> reviews = [];

  /// Set to fail the next loads or changes.
  Object? loadError;
  ContentProblem? problem;
  final done = <String>[];

  late final overrides = <Override>[
    adminContentRepositoryProvider.overrideWithValue(this),
    helplineRepositoryProvider.overrideWithValue(_Helplines(this)),
    articleReviewRepositoryProvider.overrideWithValue(_Reviews(this)),
  ];

  void _change(String what) {
    if (problem case final problem?) throw ContentFailure(problem);
    done.add(what);
  }

  @override
  Future<void> saveHelpline(
    String adminId,
    Helpline helpline, {
    required bool isNew,
  }) async {
    _change('${isNew ? 'add' : 'change'} ${helpline.nameEn}');
    helplines = isNew
        ? [...helplines, helpline]
        : [
            for (final line in helplines)
              line.id == helpline.id ? helpline : line,
          ];
  }

  @override
  Future<void> removeHelpline(String adminId, String id) async {
    _change('remove $id');
    helplines = [
      for (final line in helplines)
        if (line.id != id) line,
    ];
  }

  @override
  Future<void> saveReview(String adminId, ArticleReview review) async {
    _change('review ${review.articleNo} by ${review.reviewer}');
    reviews = [
      for (final other in reviews)
        if (other.articleNo != review.articleNo) other,
      review,
    ];
  }

  @override
  Future<void> removeReview(String adminId, String articleNo) async {
    _change('remove review $articleNo');
    reviews = [
      for (final review in reviews)
        if (review.articleNo != articleNo) review,
    ];
  }
}

class _Helplines implements HelplineRepository {
  _Helplines(this.content);
  final FakeAdminContent content;

  @override
  Future<List<Helpline>?> onPhone() async => null;

  @override
  Future<List<Helpline>> load() async {
    if (content.loadError case final error?) throw error;
    return content.helplines;
  }
}

class _Reviews implements ArticleReviewRepository {
  _Reviews(this.content);
  final FakeAdminContent content;

  @override
  Future<List<ArticleReview>?> onPhone() async => null;

  @override
  Future<List<ArticleReview>> load() async {
    if (content.loadError case final error?) throw error;
    return content.reviews;
  }
}
