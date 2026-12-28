abstract interface class TermsRepository {
  /// Records that the signed-in user accepts [version] of the terms of use.
  Future<void> accept(String version);
}
