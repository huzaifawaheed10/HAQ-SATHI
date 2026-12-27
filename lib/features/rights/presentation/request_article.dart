import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/router/signed_in_user.dart';

/// The article a person was reading when they went to find a lawyer. Send
/// Request starts with it chosen. It is kept for one person only.
class RequestArticle extends Notifier<String?> {
  @override
  String? build() {
    ref.watch(signedInUserProvider);
    return null;
  }

  void remember(String? number) => state = number;
}

final requestArticleProvider = NotifierProvider<RequestArticle, String?>(
  RequestArticle.new,
);
