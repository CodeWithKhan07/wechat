import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../../data/Auth/services/auth_service.dart';
import '../../data/Chat/repository/chat_repository.dart';
import '../../data/database/local_database/hive_repository.dart';
import '../../data/database/repository/user_repository.dart';
import '../../data/models/chat_model.dart';

class AllChatsController extends GetxController {
  final ChatRepository _chatRepo = Get.find<ChatRepository>();
  final UserRepository _userRepo = Get.find<UserRepository>();
  final HiveRepository hiveRepo = Get.find<HiveRepository>();

  RxList<ChatModel> chatList = <ChatModel>[].obs;
  RxBool isLoading = true.obs;
  RxString searchQuery = ''.obs;
  StreamSubscription? _chatSub;

  // Typing status: chatId → true/false
  RxMap<String, bool> typingStatuses = <String, bool>{}.obs;
  final Map<String, StreamSubscription> _typingSubs = {};

  String get currentUserId => Get.find<AuthService>().user?.uid ?? '';

  @override
  void onInit() {
    super.onInit();
    if (currentUserId.isNotEmpty) {
      _loadFromCache();
      _bindChatList();
    }
  }

  void _loadFromCache() {
    final cached = hiveRepo.getCachedConversations();
    if (cached.isNotEmpty) {
      chatList.assignAll(cached);
      isLoading.value = false;
    }
  }

  void _bindChatList() {
    _chatSub?.cancel();
    _chatSub = _chatRepo
        .getConversations(currentUserId)
        .listen(
          (snapshot) async {
            final allSyncedChats = snapshot.docs.map((doc) {
              return ChatModel.fromMap(
                doc.data()..['id'] = doc.id,
                currentUserId: currentUserId,
              );
            }).toList();
            final visibleChats = allSyncedChats
                .where((chat) => !chat.isDeleted)
                .toList();
            await hiveRepo.cacheAllConversations(visibleChats);

            chatList.assignAll(visibleChats);
            _cacheParticipantUsers(visibleChats);
            if (isLoading.value) isLoading.value = false;
          },
          onError: (e) {
            debugPrint("Error binding chats: \$e");
            isLoading.value = false;
          },
        );
  }

  final Map<String, StreamSubscription> _userSubs = {};
  final Map<String, StreamSubscription> _unreadSubs = {};
  static const int _maxActiveUserStreams = 15;

  ChatRepository get chatRepo => _chatRepo;

  void _cacheParticipantUsers(List<ChatModel> chats) {
    final activeIds = chats
        .take(_maxActiveUserStreams)
        .map(
          (c) => c.participants.firstWhere(
            (id) => id != currentUserId,
            orElse: () => '',
          ),
        )
        .where((id) => id.isNotEmpty)
        .toSet();

    // Cancel and remove subscriptions for IDs that fall off the active list
    final idsToRemove = _userSubs.keys
        .where((id) => !activeIds.contains(id))
        .toList();
    for (var id in idsToRemove) {
      _userSubs[id]?.cancel();
      _userSubs.remove(id);
    }

    _bindUnreadAndDeliveryStreams(chats, activeIds);
    _bindTypingStreams(chats, activeIds);

    // Process all chats for immediate caching
    for (final chat in chats) {
      final otherId = chat.participants.firstWhere(
        (id) => id != currentUserId,
        orElse: () => '',
      );

      if (otherId.isEmpty) continue;

      // Ensure we AT LEAST have the user data once for old chats
      if (hiveRepo.getCachedUser(otherId) == null &&
          !activeIds.contains(otherId)) {
        _userRepo.getUserData(userid: otherId).then((user) {
          if (user != null) {
            hiveRepo.cacheUser(user).then((_) => chatList.refresh());
          }
        });
      }

      // Hook up realtime stream for the active threshold
      if (activeIds.contains(otherId) && !_userSubs.containsKey(otherId)) {
        _userSubs[otherId] = _userRepo.getUserStream(otherId).listen((user) {
          if (user != null) {
            hiveRepo.cacheUser(user).then((_) => chatList.refresh());
          }
        });
      }
    }
  }

  void _bindTypingStreams(
    List<ChatModel> chats,
    Set<String> activeIds,
  ) {
    // Cancel subscriptions for chats that are no longer active
    final activeChatIds = chats
        .where((c) {
          final otherId = c.participants.firstWhere(
            (id) => id != currentUserId,
            orElse: () => '',
          );
          return activeIds.contains(otherId);
        })
        .map((c) => c.id)
        .toSet();

    final toRemove = _typingSubs.keys
        .where((id) => !activeChatIds.contains(id))
        .toList();
    for (var chatId in toRemove) {
      _typingSubs[chatId]?.cancel();
      _typingSubs.remove(chatId);
      typingStatuses.remove(chatId);
    }

    // Subscribe to typing status for the other user in each active chat
    for (final chat in chats) {
      if (!activeChatIds.contains(chat.id)) continue;
      if (_typingSubs.containsKey(chat.id)) continue;

      final otherId = chat.participants.firstWhere(
        (id) => id != currentUserId,
        orElse: () => '',
      );
      if (otherId.isEmpty) continue;

      _typingSubs[chat.id] = _userRepo
          .watchTypingStatus(chatId: chat.id, userId: otherId)
          .listen((typing) {
        typingStatuses[chat.id] = typing;
      });
    }
  }

  void _bindUnreadAndDeliveryStreams(
    List<ChatModel> chats,
    Set<String> activeIds,
  ) {
    // Determine active chat IDs mapping to those active participants
    final activeChatIds = chats
        .where((c) {
          final otherId = c.participants.firstWhere(
            (id) => id != currentUserId,
            orElse: () => '',
          );
          return activeIds.contains(otherId);
        })
        .map((c) => c.id)
        .toSet();

    // Cleanup falling off streams
    final chatsToRemove = _unreadSubs.keys
        .where((id) => !activeChatIds.contains(id))
        .toList();
    for (var chatId in chatsToRemove) {
      _unreadSubs[chatId]?.cancel();
      _unreadSubs.remove(chatId);
    }

    // Bind incoming message watcher
    for (final chatId in activeChatIds) {
      if (!_unreadSubs.containsKey(chatId)) {
        _unreadSubs[chatId] = _chatRepo
            .getUnreadMessages(chatId, currentUserId)
            .listen((snapshot) {
              if (snapshot.docs.isNotEmpty) {
                // Found unread incoming messages! Since the app is open on the AllChats list,
                // we actively receive them, so mark them specifically as DELIVERED instantly.
                for (var doc in snapshot.docs) {
                  final deliveredTo = List<String>.from(
                    doc.data()['deliveredTo'] ?? [],
                  );
                  if (!deliveredTo.contains(currentUserId)) {
                    _chatRepo.markMessageAsDelivered(
                      chatId: chatId,
                      messageId: doc.id,
                      userId: currentUserId,
                    );
                  }
                }
              }
            });
      }
    }
  }

  Future<void> deleteChat(String chatId) async {
    try {
      chatList.removeWhere((c) => c.id == chatId);
      await _chatRepo.deleteChat(chatId, currentUserId);
      await hiveRepo.deleteChat(chatId);
    } catch (e) {
      debugPrint('Error deleting chat: \$e');
    }
  }

  List<ChatModel> get filteredChats {
    if (searchQuery.value.isEmpty) return chatList;
    final q = searchQuery.value.toLowerCase();
    return chatList.where((chat) {
      final otherId = chat.participants.firstWhere(
        (id) => id != currentUserId,
        orElse: () => '',
      );
      final user = hiveRepo.getCachedUser(otherId);
      return (user?.name.toLowerCase().contains(q) ?? false) ||
          chat.lastMessage.toLowerCase().contains(q);
    }).toList();
  }

  @override
  void onClose() {
    _chatSub?.cancel();
    for (var sub in _userSubs.values) {
      sub.cancel();
    }
    _userSubs.clear();
    for (var sub in _unreadSubs.values) {
      sub.cancel();
    }
    _unreadSubs.clear();
    for (var sub in _typingSubs.values) {
      sub.cancel();
    }
    _typingSubs.clear();
    super.onClose();
  }
}
