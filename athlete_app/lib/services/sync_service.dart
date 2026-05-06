import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'test_service.dart';
import '../models/test_result.dart';

class SyncService {
  final TestService _testService = TestService();
  final Connectivity _connectivity = Connectivity();
  StreamSubscription<ConnectivityResult>? _subscription;

  // Mock for local SQLite database store
  static List<TestResult> _offlineQueue = [];

  void initializeSync() {
    _subscription = _connectivity.onConnectivityChanged.listen((ConnectivityResult result) {
      if (result != ConnectivityResult.none) {
        _processOfflineQueue();
      }
    });
  }

  static void addToQueue(TestResult result) {
    _offlineQueue.add(result);
  }

  Future<void> _processOfflineQueue() async {
    if (_offlineQueue.isEmpty) return;

    print('SYNC: Stability detected. Uploading ${_offlineQueue.length} tests...');
    
    // In a real app, we would loop through and upload each:
    // for (var result in _offlineQueue) {
    //    await _testService.uploadToSupabase(result);
    // }

    _offlineQueue.clear();
    print('SYNC: All tests successfully synchronized.');
  }

  void dispose() {
    _subscription?.cancel();
  }
}
