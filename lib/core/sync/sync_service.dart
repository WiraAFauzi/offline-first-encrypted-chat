import 'dart:async';
import 'dart:math';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../../features/chat/data/repositories/chat_repository_impl.dart';

class SyncService {
  final ChatRepositoryImpl repository;
  final Connectivity _connectivity = Connectivity();

  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;

  bool _isSyncing = false;
  int _retryCount = 0;

  SyncService(this.repository);

  void start() {
    _connectivitySub =
        _connectivity.onConnectivityChanged.listen((results) {
      if (_hasConnection(results)) {
        syncNow();
      }
    });

    _initialCheck();
  }

  Future<void> _initialCheck() async {
    final results = await _connectivity.checkConnectivity();
    if (_hasConnection(results)) {
      await syncNow();
    }
  }

  bool _hasConnection(List<ConnectivityResult> results) {
    return results.any((result) => result != ConnectivityResult.none);
  }

  Future<void> syncNow() async {
    if (_isSyncing) return;

    _isSyncing = true;

    try {
      await repository.syncMessages();
      await repository.fetchRemoteMessages();
      _retryCount = 0;
    } catch (_) {
      await _handleFailure();
    } finally {
      _isSyncing = false;
    }
  }

  Future<void> _handleFailure() async {
    _retryCount++;
    final delay = min(pow(2, _retryCount).toInt(), 60);
    await Future.delayed(Duration(seconds: delay));
    await syncNow();
  }

  void dispose() {
    _connectivitySub?.cancel();
  }
}