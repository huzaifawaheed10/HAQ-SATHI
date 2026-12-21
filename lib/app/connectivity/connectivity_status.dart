import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Reports whether the device has a network connection. Device state only:
/// no backend call and no location.
abstract interface class ConnectivityRepository {
  Future<bool> isOnline();
  Stream<bool> onlineChanges();
}

final class DeviceConnectivityRepository implements ConnectivityRepository {
  DeviceConnectivityRepository({Connectivity? connectivity})
    : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;

  @override
  Future<bool> isOnline() async =>
      _hasNetwork(await _connectivity.checkConnectivity());

  @override
  Stream<bool> onlineChanges() =>
      _connectivity.onConnectivityChanged.map(_hasNetwork);

  // An empty list, or only `none`, means no connection.
  static bool _hasNetwork(List<ConnectivityResult> results) =>
      results.any((result) => result != ConnectivityResult.none);
}

final connectivityRepositoryProvider = Provider<ConnectivityRepository>(
  (ref) => DeviceConnectivityRepository(),
);

/// True when online. Emits the current state first, then each change.
final onlineStatusProvider = StreamProvider.autoDispose<bool>(
  (ref) async* {
    final repository = ref.watch(connectivityRepositoryProvider);
    yield await repository.isOnline();
    yield* repository.onlineChanges();
  },
  // Failures show their state at once; no automatic background retries.
  retry: (_, _) => null,
);
