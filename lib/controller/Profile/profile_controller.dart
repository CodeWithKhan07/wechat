import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:wechat/data/service/push_notification_service.dart';
import 'package:wechat/routes/app_routes.dart';

import '../../data/Auth/services/auth_service.dart';
import '../../data/database/local_database/hive_repository.dart';
import '../../data/database/repository/user_repository.dart';
import '../../data/models/user_model.dart';
import '../../data/service/media_upload_service.dart';
import '../../utils/app_utils.dart';

class ProfileController extends GetxController {
  final UserRepository userRepository = Get.find<UserRepository>();
  final HiveRepository hiveRepo = Get.find<HiveRepository>();
  final MediaUploadService profileUploadService = MediaUploadService();
  final AuthService authService = Get.find<AuthService>();
  final ImagePicker _picker = ImagePicker();

  // Cache freshness is managed by the real-time Firestore stream subscription.
  // A manual TTL field is not needed — the stream updates Hive on every change.

  Rxn<UserModel> currentUser = Rxn<UserModel>();
  final nameController = TextEditingController();
  final usernameController = TextEditingController();
  RxBool isEditing = false.obs;
  RxBool loading = false.obs;
  RxString imagePath = ''.obs;

  StreamSubscription<UserModel?>? _userSub;

  @override
  void onInit() {
    super.onInit();
    final user = authService.user;
    if (user != null) {
      debugPrint('[ProfileController] Initializing for ${user.uid}');
      _loadFromCache(user.uid);
      _subscribeToUserStream(user.uid);
    } else {
      loading.value = false;
      debugPrint('[ProfileController] No authenticated user');
    }
  }

  @override
  void onClose() {
    _userSub?.cancel();
    nameController.dispose();
    usernameController.dispose();
    super.onClose();
  }

  // ── Private helpers ──────────────────────────────────────────────────────

  void _loadFromCache(String uid) {
    try {
      final cached = hiveRepo.getCachedUser(uid);
      if (cached != null) {
        debugPrint('[ProfileController] Cache hit: ${cached.name}');
        _updateUIState(cached);
      } else {
        debugPrint('[ProfileController] No cache for $uid');
        loading.value = true;
      }
    } catch (e) {
      debugPrint('[ProfileController] Cache read error: $e');
    }
  }

  /// Subscribe to real-time Firestore snapshot.
  /// Every snapshot: update UI + write to Hive.
  void _subscribeToUserStream(String uid) {
    _userSub?.cancel();
    _userSub = userRepository.getCurrentUserStream(uid).listen(
      (user) {
        if (user != null) {
          debugPrint('[ProfileController] Stream update: ${user.name}');
          _updateUIState(user);
          hiveRepo.cacheUser(user);
        }
        loading.value = false;
      },
      onError: (e) {
        debugPrint('[ProfileController] Stream error: $e');
        loading.value = false;
      },
    );
  }

  void _updateUIState(UserModel user) {
    currentUser.value = user;
    // Only overwrite text fields when not actively editing
    if (!isEditing.value) {
      nameController.text = user.name;
      usernameController.text = user.username;
    }
  }

  void cancelEdit() {
    isEditing.value = false;
    imagePath.value = '';
    final user = currentUser.value;
    if (user != null) {
      nameController.text = user.name;
      usernameController.text = user.username;
    }
  }

  Future<void> updateProfile() async {
    if (nameController.text.trim().isEmpty ||
        usernameController.text.trim().isEmpty) {
      AppUtils.showToast(msg: 'Fields cannot be empty');
      return;
    }

    final current = currentUser.value;
    if (current == null) {
      AppUtils.showToast(msg: 'User data not loaded yet');
      return;
    }

    loading.value = true;
    try {
      String? finalImageUrl = current.profilePicUrl;
      if (imagePath.value.isNotEmpty) {
        finalImageUrl = await profileUploadService.uploadProfile(
          path: imagePath.value,
        );
      }

      final newUsername = usernameController.text.trim();
      if (newUsername != current.username) {
        final taken = await userRepository.isUsernameTaken(newUsername);
        if (taken) {
          AppUtils.showToast(msg: 'Username already taken');
          return;
        }
      }

      final updatedUser = UserModel(
        id: current.id,
        email: current.email,
        name: nameController.text.trim(),
        username: newUsername,
        profilePicUrl: finalImageUrl,
        pushToken: current.pushToken,
        isOnline: current.isOnline,
        lastOnline: current.lastOnline,
      );
      await userRepository.updateUser(updatedUser);
      isEditing.value = false;
      imagePath.value = '';
      AppUtils.showToast(msg: 'Profile updated successfully');
    } catch (e) {
      debugPrint('[ProfileController] Update error: $e');
      AppUtils.showToast(msg: 'Failed to update profile');
    } finally {
      loading.value = false;
    }
  }

  Future<void> pickImage() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 70,
      );
      if (image != null) imagePath.value = image.path;
    } catch (e) {
      AppUtils.showToast(msg: 'Failed to pick image');
    }
  }

  Future<void> handleToken() async {
    try {
      final user = authService.user;
      if (user != null) {
        await PushNotificationService.to.setupToken(user.uid);
      }
    } catch (e) {
      debugPrint('[ProfileController] Token error: $e');
    }
  }

  Future<void> completeProfile() async {
    if (imagePath.value.isEmpty) {
      AppUtils.showToast(msg: 'Please select a profile picture');
      return;
    }
    if (nameController.text.trim().isEmpty ||
        usernameController.text.trim().isEmpty) {
      AppUtils.showToast(msg: 'All fields are required');
      return;
    }

    loading.value = true;
    try {
      final user = authService.user;
      if (user == null) {
        AppUtils.showToast(msg: 'Session expired — please log in again');
        Get.offAllNamed(RouteNames.login);
        return;
      }

      final url = await profileUploadService.uploadProfile(
        path: imagePath.value,
      );

      final isUsernameTaken = await userRepository.isUsernameTaken(
        usernameController.text.trim(),
      );
      if (isUsernameTaken) {
        AppUtils.showToast(msg: 'Username already taken, try another');
        return;
      }

      final newUser = UserModel(
        id: user.uid,
        email: user.email ?? 'no-email@wechat.app',
        name: nameController.text.trim(),
        username: usernameController.text.trim(),
        profilePicUrl: url,
      );

      await userRepository.saveUser(newUser);
      await hiveRepo.cacheUser(newUser);
      await handleToken();

      AppUtils.showToast(msg: 'Profile created successfully!');
      Get.offAllNamed(RouteNames.home);
    } catch (e) {
      debugPrint('[ProfileController] completeProfile error: $e');
      AppUtils.showToast(msg: 'Something went wrong. Please try again.');
    } finally {
      loading.value = false;
    }
  }
}
