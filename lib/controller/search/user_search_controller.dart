import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

import '../../data/Auth/services/auth_service.dart';
import '../../data/database/repository/user_repository.dart';
import '../../data/models/user_model.dart';

class UserSearchController extends GetxController {
  final UserRepository _userRepo = Get.find<UserRepository>();
  final _storage = GetStorage();
  final String _recentKey = 'recent_searches';

  // Observable Lists
  RxList<UserModel> suggestedUsers = <UserModel>[].obs;
  RxList<UserModel> searchResults = <UserModel>[].obs;
  RxList<UserModel> recentSearches = <UserModel>[].obs;

  // Stream Subscriptions
  StreamSubscription? _suggestedSub;
  final Map<String, StreamSubscription> _individualUserSubs = {};

  RxBool isLoading = false.obs;
  RxString query = "".obs;

  String get currentUid => AuthService.to.user?.uid ?? '';

  @override
  void onInit() {
    super.onInit();
    loadRecentSearches();
    listenToSuggestedUsers(); // Changed from Future to Stream listener
  }

  @override
  void onClose() {
    _suggestedSub?.cancel();
    for (var sub in _individualUserSubs.values) {
      sub.cancel();
    }
    _individualUserSubs.clear();
    super.onClose();
  }

  // ── Suggested Users Stream ──────────────────────────────────────────────

  void listenToSuggestedUsers() {
    if (currentUid.isEmpty) return;

    isLoading.value = true;
    _suggestedSub?.cancel();

    // Listening to the stream from repository
    _suggestedSub = _userRepo
        .watchAllUsers(currentUid)
        .listen(
          (users) {
            suggestedUsers.assignAll(users);
            isLoading.value = false;

            // Also ensure we update these users in other lists if they exist there
            for (var user in users) {
              _syncUserAcrossLists(user);
            }
          },
          onError: (e) {
            isLoading.value = false;
            debugPrint('Error in suggested users stream: $e');
          },
        );
  }

  // ── Real-time Sync Logic (Individual Listeners) ─────────────────────────

  /// This syncs data for users that come from Search or Recent results
  void _listenToIndividualUser(String userId) {
    if (_individualUserSubs.containsKey(userId)) return;

    _individualUserSubs[userId] = _userRepo.watchUser(userId).listen((
      updatedUser,
    ) {
      if (updatedUser == null) return;
      _syncUserAcrossLists(updatedUser);
    });
  }

  void _syncUserAcrossLists(UserModel updatedUser) {
    final userId = updatedUser.id;

    // Update in Search Results
    int searchIdx = searchResults.indexWhere((u) => u.id == userId);
    if (searchIdx != -1) searchResults[searchIdx] = updatedUser;

    // Update in Recent Searches
    int recentIdx = recentSearches.indexWhere((u) => u.id == userId);
    if (recentIdx != -1) {
      recentSearches[recentIdx] = updatedUser;
      _saveRecentToStorage();
    }
  }

  // ── Searching Logic ─────────────────────────────────────────────────────

  Future<void> searchUsers(String val) async {
    query.value = val;
    if (val.trim().isEmpty) {
      searchResults.clear();
      return;
    }

    isLoading.value = true;
    try {
      final results = await _userRepo.searchUsers(val, currentUid);
      searchResults.assignAll(results);

      // Attach individual listeners for search results to keep them live
      for (var user in results) {
        if (user.id != null) _listenToIndividualUser(user.id!);
      }
    } catch (e) {
      debugPrint('Search error: $e');
      searchResults.clear();
    } finally {
      isLoading.value = false;
    }
  }

  // ── Recent Searches Logic ───────────────────────────────────────────────

  void loadRecentSearches() {
    try {
      List<dynamic>? stored = _storage.read<List<dynamic>>(_recentKey);
      if (stored != null) {
        final users = stored
            .map((e) => UserModel.fromJson(e as Map<String, dynamic>))
            .toList();
        recentSearches.assignAll(users);

        for (var user in users) {
          if (user.id != null) _listenToIndividualUser(user.id!);
        }
      }
    } catch (e) {
      debugPrint('Error loading recent searches: $e');
    }
  }

  void addToRecent(UserModel user) {
    if (user.id == null) return;

    recentSearches.removeWhere((element) => element.id == user.id);
    recentSearches.insert(0, user);
    if (recentSearches.length > 5) recentSearches.removeLast();

    _saveRecentToStorage();
    _listenToIndividualUser(user.id!);
  }

  void _saveRecentToStorage() {
    _storage.write(_recentKey, recentSearches.map((e) => e.toJson()).toList());
  }

  void clearRecent() {
    recentSearches.clear();
    _storage.remove(_recentKey);
  }
}
