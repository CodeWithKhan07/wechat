import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../data/Auth/services/auth_service.dart';
import '../../data/database/repository/user_repository.dart';
import '../../services/connectivity_service.dart';
class AppLifecycleController extends GetxController
    with WidgetsBindingObserver {
  final UserRepository _userRepo = Get.find<UserRepository>();
  final AuthService _authService = Get.find<AuthService>();
  final ConnectivityService _connectivityService = ConnectivityService();

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    _setupPresence();
    _setupConnectivityMonitoring();
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    super.onClose();
  }
  void _setupPresence() {
    final uid = _authService.user?.uid;
    if (uid == null) return;
    _userRepo.setupRTDBPresence(uid);
  }

  // ── Lifecycle ─────────────────────────────────────────────────────────────

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    final uid = _authService.user?.uid;
    if (uid == null) return;

    switch (state) {
      case AppLifecycleState.resumed:
        debugPrint('[AppLifecycle] Resumed');
      
        _userRepo.setupRTDBPresence(uid);
        break;

      case AppLifecycleState.inactive:
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
      case AppLifecycleState.detached:
        debugPrint('[AppLifecycle] Background/detached — setting offline');
    
        _userRepo.setOffline(uid);
        break;
    }
  }

  // ── Connectivity ──────────────────────────────────────────────────────────

  void _setupConnectivityMonitoring() {
    _connectivityService.onOffline(() {
      debugPrint('[AppLifecycle] Connectivity lost');
      final uid = _authService.user?.uid;
      if (uid != null) _userRepo.setOffline(uid);
    });

    _connectivityService.onOnline(() {
      debugPrint('[AppLifecycle] Connectivity restored');
      final uid = _authService.user?.uid;
      if (uid != null) _userRepo.setupRTDBPresence(uid);
    });
  }
}
