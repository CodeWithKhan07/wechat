import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/cupertino.dart';
import 'package:get/get.dart';
import 'package:wechat/data/Auth/repository/auth_repository.dart';
import 'package:wechat/data/Auth/services/auth_service.dart';
import 'package:wechat/data/database/local_database/hive_repository.dart';
import 'package:wechat/data/database/repository/user_repository.dart';
import 'package:wechat/routes/app_routes.dart';
import 'package:wechat/utils/app_exceptions.dart';
import 'package:wechat/utils/app_utils.dart';

import '../../controller/Profile/profile_controller.dart';
import '../../controller/chat/all_chats_controller.dart';
import '../../controller/search/user_search_controller.dart';
import '../../data/service/push_notification_service.dart';

class AuthController extends GetxController {
  final AuthRepository _authRepository = Get.find<AuthRepository>();
  final UserRepository _userRepository = Get.find<UserRepository>();
  final AuthService _authService = Get.find<AuthService>();
  final HiveRepository _hiveRepository = Get.find<HiveRepository>();

  RxBool loading = false.obs;
  RxBool showPassword = false.obs;

  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  StreamSubscription<User?>? _authStateSub;

  void togglePasswordVisibility() => showPassword.value = !showPassword.value;

  @override
  void onInit() {
    super.onInit();
    _listenToAuthState();
  }

  @override
  void onClose() {
    _authStateSub?.cancel();
    // emailController.dispose();
    // passwordController.dispose();
    super.onClose();
  }

  void _listenToAuthState() {
    _authStateSub = _authService.authStateStream.listen((user) {
      if (user == null) {
        final route = Get.currentRoute;
        if (route != RouteNames.login && route != RouteNames.splash) {
          debugPrint('[Auth] External sign-out detected — clearing state');
          _clearAppState();
          Get.offAllNamed(RouteNames.login);
        }
      }
    });
  } // ── Login / Sign-up ───────────────────────────────────────────────────────

  Future<void> loginWithEmail() async {
    loading.value = true;
    try {
      debugPrint('[Auth] Email login…');
      final credential = await _authRepository.loginWithEmailandPass(
        email: emailController.text.trim(),
        password: passwordController.text,
      );
      AppUtils.showToast(msg: 'Logged in successfully');
      await _handlePostLoginRouting(credential?.user);
    } catch (e) {
      AppUtils.showToast(msg: _getErrorMessage(e));
    } finally {
      loading.value = false;
    }
  }

  Future<void> signUpWithEmail() async {
    loading.value = true;
    try {
      await _authRepository.signupWithEmailandPass(
        email: emailController.text.trim(),
        password: passwordController.text,
      );
      AppUtils.showToast(msg: 'Account created successfully');
      Get.offAllNamed(RouteNames.createProfile);
    } catch (e) {
      AppUtils.showToast(msg: _getErrorMessage(e));
    } finally {
      loading.value = false;
    }
  }

  Future<void> loginWithGoogle() async {
    loading.value = true;
    try {
      debugPrint('[Auth] Google sign-in…');
      final credential = await _authRepository.loginWithGoogle();
      AppUtils.showToast(msg: 'Logged in with Google');
      await _handlePostLoginRouting(credential?.user);
    } catch (e) {
      AppUtils.showToast(msg: _getErrorMessage(e));
    } finally {
      loading.value = false;
    }
  }

  Future<void> forgotPassword({required String email}) async {
    loading.value = true;
    try {
      await _authRepository.forgotPassword(email: email);
      AppUtils.showToast(
        msg: 'Password reset email sent. Please check your inbox.',
      );
      Get.offAllNamed(RouteNames.login);
    } catch (e) {
      AppUtils.showToast(msg: _getErrorMessage(e));
    } finally {
      loading.value = false;
    }
  } // ── Logout ────────────────────────────────────────────────────────────────

  Future<void> logout() async {
    try {
      final uid = _authService.user?.uid;

      if (uid != null) {
        // Mark offline in RTDB before signing out
        _userRepository
            .setOffline(uid)
            .catchError((e) => debugPrint('[Auth] setOffline error: $e'));
      }

      await _authRepository.logOut();
      await PushNotificationService.to.clearTokenCache();
      _clearAppState();

      AppUtils.showToast(msg: 'Logged out');
      Get.offAllNamed(RouteNames.login);
    } catch (e) {
      debugPrint('[Auth] Logout error: $e');
      AppUtils.showToast(msg: 'Error logging out. Please try again.');
      Get.offAllNamed(RouteNames.login);
    }
  } // ── Private helpers ───────────────────────────────────────────────────────

  Future<void> _handlePostLoginRouting(User? user) async {
    if (user == null) return;
    try {
      debugPrint('[Auth] Post-login init for ${user.uid}');

      final hasProfile = await _userRepository.checkUserProfile(user.uid);
      if (!hasProfile) {
        Get.offAllNamed(RouteNames.createProfile);
        return;
      }

      // Fetch + cache user data before navigating (with retry)
      await _initializeCurrentUserData(user.uid);

      // Non-blocking: RTDB presence + FCM token
      _userRepository
          .setupRTDBPresence(user.uid)
          .catchError((e) => debugPrint('[Auth] Presence setup error: $e'));
      handleTokenUpdate().catchError(
        (e) => debugPrint('[Auth] Token setup error: $e'),
      );

      debugPrint('[Auth] Navigation → home');
      Get.offAllNamed(RouteNames.home);
    } catch (e) {
      debugPrint('[Auth] Post-login error: $e');
      AppUtils.showToast(msg: 'Error loading user data. Please try again.');
      Get.offAllNamed(RouteNames.login);
    }
  }

  Future<void> _initializeCurrentUserData(String userId) async {
    const maxRetries = 3;
    for (int attempt = 1; attempt <= maxRetries; attempt++) {
      try {
        debugPrint('[Auth] Fetching user data (attempt $attempt/$maxRetries)');
        final userData = await _userRepository.getUserData(userid: userId);
        if (userData != null) {
          await _hiveRepository.cacheUser(userData);
          final verify = _hiveRepository.getCachedUser(userId);
          if (verify != null) {
            debugPrint('[Auth] ✓ User cached: ${verify.name}');
            return;
          }
          throw Exception('Cache verification failed');
        }
        throw Exception('User data returned null');
      } catch (e) {
        debugPrint('[Auth] Attempt $attempt failed: $e');
        if (attempt < maxRetries) {
          await Future.delayed(Duration(milliseconds: 500 * attempt));
        }
      }
    }
    throw Exception('Failed to fetch user data after $maxRetries attempts');
  }

  void _clearAppState() {
    try {
      _hiveRepository.clearCache();
      Get.delete<AllChatsController>(force: true);
      Get.delete<UserSearchController>(force: true);
      Get.delete<ProfileController>(force: true);
    } catch (e) {
      debugPrint('[Auth] clearAppState: $e');
    }
  }

  Future<void> handleTokenUpdate() async {
    final uid = _authService.user?.uid;
    if (uid != null) await PushNotificationService.to.setupToken(uid);
  }

  String _getErrorMessage(dynamic e) {
    if (e is AuthException) return e.message;
    if (e is Exception) return e.toString();
    return 'An unexpected error occurred. Please try again.';
  }
}
