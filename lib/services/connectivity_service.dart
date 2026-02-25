import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

class ConnectivityService extends GetxService {
  static final ConnectivityService _instance = ConnectivityService._internal();
  final Connectivity _connectivity = Connectivity();

  bool _isOnline = true;
  final List<void Function()> _onlineCallbacks = [];
  final List<void Function()> _offlineCallbacks = [];

  ConnectivityService._internal();

  factory ConnectivityService() => _instance;

  @override
  void onInit() {
    super.onInit();
    init();
  }

  Future<void> init() async {
    // connectivity_plus v7+ returns List<ConnectivityResult>
    final results = await _connectivity.checkConnectivity();
    _isOnline = _hasConnection(results);
    debugPrint(
      '[Connectivity] Initial: ${_isOnline ? "ONLINE" : "OFFLINE"} $results',
    );

    _connectivity.onConnectivityChanged.listen((results) {
      final wasOnline = _isOnline;
      _isOnline = _hasConnection(results);
      debugPrint(
        '[Connectivity] Changed: ${_isOnline ? "ONLINE" : "OFFLINE"} $results',
      );
      if (!wasOnline && _isOnline) {
        debugPrint('[Connectivity] Back online — triggering callbacks');
        _notifyOnline();
      } else if (wasOnline && !_isOnline) {
        debugPrint('[Connectivity] Gone offline — triggering callbacks');
        _notifyOffline();
      }
    });
  }

  /// True only when at least one non-none result exists.
  bool _hasConnection(List<ConnectivityResult> results) {
    return results.isNotEmpty &&
        results.any((r) => r != ConnectivityResult.none);
  }

  bool get isOnline => _isOnline;

  bool get isOffline => !_isOnline;

  void onOnline(void Function() callback) => _onlineCallbacks.add(callback);

  void onOffline(void Function() callback) => _offlineCallbacks.add(callback);

  void removeOnlineCallback(void Function() callback) =>
      _onlineCallbacks.remove(callback);

  void removeOfflineCallback(void Function() callback) =>
      _offlineCallbacks.remove(callback);

  void _notifyOnline() {
    for (final cb in List.of(_onlineCallbacks)) {
      try {
        cb();
      } catch (e) {
        debugPrint('[Connectivity] Error in online callback: $e');
      }
    }
  }

  void _notifyOffline() {
    for (final cb in List.of(_offlineCallbacks)) {
      try {
        cb();
      } catch (e) {
        debugPrint('[Connectivity] Error in offline callback: $e');
      }
    }
  }
}
