abstract interface class ConsentRepository {
  Future<void> accept(String version);
}
