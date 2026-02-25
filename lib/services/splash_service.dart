import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:wechat/data/Auth/services/auth_service.dart';
import 'package:wechat/data/database/local_database/hive_repository.dart';
import 'package:wechat/data/database/repository/user_repository.dart';
import 'package:wechat/routes/app_routes.dart';

class SplashService {
  static final AuthService _authService = Get.find<AuthService>();
  static final UserRepository _userRepo = Get.find<UserRepository>();
  static final HiveRepository _hiveRepo = Get.find<HiveRepository>();

  static Future<void> handleAppRouting() async {
    // Artificial delay for splash branding
    await Future.delayed(const Duration(seconds: 3));

    // 1. Check if user is logged in (Firebase Auth)
    if (_authService.user == null) {
      debugPrint(
        '[SplashService] No authenticated user - redirecting to login',
      );
      Get.offAllNamed(RouteNames.login);
      return;
    }

    try {
      final userId = _authService.user!.uid;
      debugPrint('[SplashService] User logged in: $userId');

      // 2. Check if user has completed their Firestore profile
      final bool hasProfile = await _userRepo.checkUserProfile(userId);

      if (hasProfile) {
        // 3. Ensure user data is cached before navigating to home
        debugPrint(
          '[SplashService] Profile exists, ensuring user data is cached...',
        );
        final cachedUser = _hiveRepo.getCachedUser(userId);
        if (cachedUser == null) {
          debugPrint(
            '[SplashService] User data not in cache, fetching from Firestore...',
          );
          try {
            final userData = await _userRepo.getUserData(userid: userId);
            if (userData != null) {
              await _hiveRepo.cacheUser(userData);
              debugPrint('[SplashService] User data cached: ${userData.name}');
            }
          } catch (e) {
            debugPrint('[SplashService] Error caching user data: $e');
            // Continue anyway - ProfileController will try to load it
          }
        } else {
          debugPrint(
            '[SplashService] User data already cached: ${cachedUser.name}',
          );
        }

        // Re-register RTDB presence so onDisconnect is live for this session.
        _userRepo
            .setupRTDBPresence(userId)
            .catchError((e) => debugPrint('[SplashService] Presence error: $e'));
        Get.offAllNamed(RouteNames.home);
      } else {
        // User is authenticated but hasn't set name/username/photo
        debugPrint(
          '[SplashService] Profile incomplete - redirecting to profile creation',
        );
        Get.offAllNamed(RouteNames.createProfile);
      }
    } catch (e) {
      // Handle network errors during splash
      debugPrint('[SplashService] Error during routing: $e');
      Get.offAllNamed(RouteNames.login);
    }
  }
}
