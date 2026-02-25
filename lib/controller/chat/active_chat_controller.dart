import 'dart:async';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:path_provider/path_provider.dart';
import 'package:video_thumbnail/video_thumbnail.dart';
import 'package:wechat_assets_picker/wechat_assets_picker.dart';

import '../../data/Auth/services/auth_service.dart';
import '../../data/Chat/repository/chat_repository.dart';
import '../../data/database/local_database/hive_repository.dart';
import '../../data/database/repository/user_repository.dart';
import '../../data/models/chat_model.dart';
import '../../data/models/messege_model.dart';
import '../../data/models/messege_status.dart';
import '../../data/models/user_model.dart';
import '../../data/service/hive_firebase_sync_service.dart';
import '../../data/service/media_upload_service.dart';
import '../../data/service/offline_message_handler.dart';
import '../../data/service/post_notification_service.dart';
import '../../services/connectivity_service.dart';
import '../../utils/app_utils.dart';
import 'all_chats_controller.dart';

Future<String?> _generateThumbnailIsolate(Map<String, dynamic> params) async {
  return await VideoThumbnail.thumbnailFile(
    video: params['path'],
    thumbnailPath: params['tempDir'],
    imageFormat: ImageFormat.JPEG,
    quality: 50,
  );
}

class ActiveChatController extends GetxController {
  final ChatRepository _chatRepo = Get.find<ChatRepository>();
  final MediaUploadService _uploadService = MediaUploadService();
  final UserRepository _userRepo = Get.find<UserRepository>();
  final HiveRepository _hiveRepo = Get.find<HiveRepository>();
  final OfflineMessageHandler _offlineHandler = OfflineMessageHandler();
  final ConnectivityService _connectivity = ConnectivityService();
  late final HiveFirebaseSyncService _syncService;

  final UserModel receiver;
  String? senderName;
  late String chatId;

  Rx<UserModel?> liveReceiverData = Rx<UserModel?>(null);
  RxBool receiverIsOnline = false.obs;
  RxString receiverLastSeen = ''.obs;
  RxBool receiverIsTyping = false.obs;

  RxList<MessageModel> messages = <MessageModel>[].obs;
  RxBool showEmoji = false.obs;
  RxBool isLoadingMore = false.obs;
  RxBool isOnline = true.obs;

  StreamSubscription? _messageSub;
  StreamSubscription? _presenceSub;
  StreamSubscription? _typingSub;
  Timer? _typingDebounce;
  DocumentSnapshot? lastDocument;
  DateTime? chatClearedAt;
  late bool hasMore;
  final int _limit = 20;

  final TextEditingController textController = TextEditingController();
  final ScrollController scrollController = ScrollController();
  final FocusNode focusNode = FocusNode();

  String get currentUserId {
    final uid = Get.find<AuthService>().user?.uid;
    if (uid == null) throw Exception('User not authenticated');
    return uid;
  }

  ActiveChatController({required this.receiver}) {
    hasMore = true;
  }

  @override
  void onInit() {
    super.onInit();
    chatId = _chatRepo.getConversationId(currentUserId, receiver.id!);
    _syncService = HiveFirebaseSyncService(hiveRepo: _hiveRepo);
    liveReceiverData.value = _hiveRepo.getCachedUser(receiver.id!) ?? receiver;
    _initializeChat();
  }

  Future<void> _initializeChat() async {
    chatClearedAt = await _chatRepo.getChatClearedAt(chatId, currentUserId);
    _fetchReceiverProfile();
    _fetchSenderName();
    _loadCachedMessages();
    _subscribeToReceiverPresence();
    _subscribeToReceiverTyping();
    _initMessageListener();
    _setupReadReceipts();
    _setupConnectivityMonitoring();

    scrollController.addListener(() {
      if (scrollController.position.pixels >=
          scrollController.position.maxScrollExtent - 200) {
        loadMoreMessages();
      }
    });

    textController.addListener(_onTextChanged);

    focusNode.addListener(() {
      if (focusNode.hasFocus) showEmoji.value = false;
    });
  }

  UserModel getReceiverData() {
    return liveReceiverData.value ??
        _hiveRepo.getCachedUser(receiver.id!) ??
        receiver;
  }

  // ── Message Loading & Deduplication ────────────────────────────────────────

  void _loadCachedMessages() {
    try {
      final cached = _hiveRepo.getCachedMessages(chatId);
      if (cached.isNotEmpty) {
        final filtered = chatClearedAt != null
            ? cached.where((m) => m.timestamp.isAfter(chatClearedAt!)).toList()
            : cached;
        messages.assignAll(filtered);
      }
    } catch (e) {
      debugPrint('[Chat] Cache load error: $e');
    }
  }

  void _initMessageListener() {
    _messageSub?.cancel();
    _messageSub = _chatRepo
        .getMessagesStream(
          currentUserId: currentUserId,
          receiverId: receiver.id!,
          limit: _limit,
          clearedAt: chatClearedAt,
        )
        .listen((snapshot) {
          final incoming = snapshot.docs
              .map((d) => MessageModel.fromMap(d.data(), docId: d.id))
              .toList();

          if (incoming.length < _limit) {
            hasMore = false;
          }

          for (final newMsg in incoming) {
            int index = messages.indexWhere((m) => m.id == newMsg.id);

            if (index == -1 && newMsg.senderId == currentUserId) {
              index = messages.indexWhere(
                (m) =>
                    (m.status == MessageStatus.sending ||
                        m.status == MessageStatus.pending) &&
                    m.text == newMsg.text &&
                    m.type == newMsg.type,
              );
            }

            if (index != -1) {
              messages[index] = newMsg;
            } else {
              if (!newMsg.deletedBy.contains(currentUserId)) {
                messages.add(newMsg);
              }
            }
          }

          if (incoming.isNotEmpty) {
            final oldestIncoming = incoming.last.timestamp;
            messages.removeWhere((local) {
              if (local.status == MessageStatus.sending ||
                  local.status == MessageStatus.pending)
                return false;
              if (local.timestamp.isAfter(oldestIncoming)) {
                return !incoming.any((inc) => inc.id == local.id);
              }
              return false;
            });
          }

          messages.sort((a, b) => b.timestamp.compareTo(a.timestamp));

          if (snapshot.docs.isNotEmpty &&
              (lastDocument == null || messages.length <= _limit)) {
            lastDocument = snapshot.docs.last;
          }

          for (final msg in incoming) {
            if (msg.senderId != currentUserId) {
              if (!msg.isDeliveredTo(currentUserId))
                _notifyMessageDelivered(msg);
              if (!msg.isReadBy(currentUserId)) _notifyMessageRead(msg);
            }
          }

          messages.refresh();
          _hiveRepo.cacheMessages(chatId, messages.take(50).toList());
        });
  }

  Future<void> loadMoreMessages() async {
    if (isLoadingMore.value || !hasMore || lastDocument == null) return;
    isLoadingMore.value = true;
    try {
      final snapshot = await _chatRepo.getMoreMessages(
        currentUserId: currentUserId,
        receiverId: receiver.id!,
        lastDoc: lastDocument!,
        limit: _limit,
        clearedAt: chatClearedAt,
      );
      if (snapshot.docs.length < _limit) hasMore = false;
      if (snapshot.docs.isNotEmpty) {
        lastDocument = snapshot.docs.last;
        final older = snapshot.docs
            .map((d) => MessageModel.fromMap(d.data(), docId: d.id))
            .toList();

        for (var m in older) {
          if (!messages.any((existing) => existing.id == m.id) &&
              !m.deletedBy.contains(currentUserId)) {
            messages.add(m);
          }
        }
        messages.sort((a, b) => b.timestamp.compareTo(a.timestamp));
      }
    } catch (e) {
      debugPrint('[Chat] Pagination error: $e');
    } finally {
      isLoadingMore.value = false;
    }
  }

  // ── Sending Logic (Text & Media) ──────────────────────────────────────────

  Future<void> sendMessage() async {
    final text = textController.text.trim();
    if (text.isEmpty) return;

    // Clear typing status immediately before sending
    _clearMyTyping();
    textController.clear();

    final tempId = 'temp_${DateTime.now().millisecondsSinceEpoch}';
    final msg = MessageModel(
      id: tempId,
      senderId: currentUserId,
      text: text,
      timestamp: DateTime.now(),
      isRead: false,
      status: _connectivity.isOnline
          ? MessageStatus.sending
          : MessageStatus.pending,
    );

    messages.insert(0, msg);
    messages.refresh();

    // NEW: Instantly update the master ChatModel in Hive so AllChats UI shows the pending state offline
    final cachedChats = _hiveRepo.getCachedConversations();
    final chatIndex = cachedChats.indexWhere((c) => c.id == chatId);
    if (chatIndex != -1) {
      final oldChat = cachedChats[chatIndex];
      final newChat = ChatModel(
        id: oldChat.id,
        participants: oldChat.participants,
        lastMessage: text,
        lastSenderId: currentUserId,
        lastTimestamp: msg.timestamp,
        isSeen: true,
        unreadCount: oldChat.unreadCount,
        lastMessageStatus: msg.status,
        lastMessageId: msg.id,
        isDeleted: oldChat.isDeleted,
      );
      cachedChats[chatIndex] = newChat;
      await _hiveRepo.cacheAllConversations(cachedChats);

      // Force UI refresh if AllChatsController is alive
      if (Get.isRegistered<AllChatsController>()) {
        Get.find<AllChatsController>().chatList.assignAll(cachedChats);
      }
    }

    try {
      await _offlineHandler.sendMessageWithOfflineSupport(
        receiverId: receiver.id!,
        message: msg,
      );
      final idx = messages.indexWhere((m) => m.id == tempId);
      if (idx != -1) {
        messages[idx] = messages[idx].copyWith(status: MessageStatus.sent);
        messages.refresh();
      }
      _sendNotification(text);
    } catch (e) {
      _handleSendError(tempId);
    }
  }

  Future<void> openMediaPicker(BuildContext context) async {
    try {
      final List<AssetEntity>? result = await AssetPicker.pickAssets(
        context,
        pickerConfig: const AssetPickerConfig(
          maxAssets: 5,
          requestType: RequestType.common,
        ),
      );
      if (result == null || result.isEmpty) return;

      for (final asset in result) {
        final File? file = await asset.file;
        if (file == null) continue;

        String? thumbPath;
        if (asset.type == AssetType.video) {
          final tempDir = (await getTemporaryDirectory()).path;
          thumbPath = await compute(_generateThumbnailIsolate, {
            'path': file.path,
            'tempDir': tempDir,
          });
        }

        final tempId = 'temp_${DateTime.now().millisecondsSinceEpoch}';
        final initialMsg = MessageModel(
          text: '',
          id: tempId,
          senderId: currentUserId,
          mediaUrl: file.path,
          thumbnailUrl: thumbPath,
          type: asset.type == AssetType.video ? 'video' : 'image',
          timestamp: DateTime.now(),
          status: MessageStatus.sending,
          isRead: false,
        );

        messages.insert(0, initialMsg);
        messages.refresh();
        _uploadAndSend(file.path, tempId, asset.type == AssetType.video);
      }
    } catch (e) {
      AppUtils.showToast(msg: 'Error picking media');
    }
  }

  Future<void> _uploadAndSend(String path, String tempId, bool isVideo) async {
    try {
      // INSTANT UI SYNC FOR MEDIA
      final cachedChats = _hiveRepo.getCachedConversations();
      final chatIndex = cachedChats.indexWhere((c) => c.id == chatId);
      if (chatIndex != -1) {
        final oldChat = cachedChats[chatIndex];
        final newChat = ChatModel(
          id: oldChat.id,
          participants: oldChat.participants,
          lastMessage: isVideo ? '🎥 Video' : '📷 Photo',
          lastSenderId: currentUserId,
          lastTimestamp: DateTime.now(),
          isSeen: true,
          unreadCount: oldChat.unreadCount,
          lastMessageStatus: MessageStatus.sending,
          lastMessageId: tempId,
          isDeleted: oldChat.isDeleted,
        );
        cachedChats[chatIndex] = newChat;
        await _hiveRepo.cacheAllConversations(cachedChats);
        if (Get.isRegistered<AllChatsController>()) {
          Get.find<AllChatsController>().chatList.assignAll(cachedChats);
        }
      }

      final secureUrl = await _uploadService.uploadMedia(
        path: path,
        isVideo: isVideo,
      );
      final idx = messages.indexWhere((m) => m.id == tempId);
      if (idx == -1) return;

      final updatedMsg = messages[idx].copyWith(mediaUrl: secureUrl);

      await _offlineHandler.sendMessageWithOfflineSupport(
        receiverId: receiver.id!,
        message: updatedMsg,
      );

      final finalIdx = messages.indexWhere((m) => m.id == tempId);
      if (finalIdx != -1) {
        messages[finalIdx] = messages[finalIdx].copyWith(
          status: MessageStatus.sent,
        );
        messages.refresh();
      }
      _sendNotification(isVideo ? '🎥 Video' : '📷 Photo');
    } catch (e) {
      _handleSendError(tempId);
    }
  }

  void _handleSendError(String id) async {
    final idx = messages.indexWhere((m) => m.id == id);
    if (idx != -1) {
      messages[idx] = messages[idx].copyWith(status: MessageStatus.failed);
      messages.refresh();

      // INSTANT UI SYNC FOR FAILED STATUS
      final cachedChats = _hiveRepo.getCachedConversations();
      final chatIndex = cachedChats.indexWhere((c) => c.id == chatId);
      if (chatIndex != -1) {
        final oldChat = cachedChats[chatIndex];
        final newChat = ChatModel(
          id: oldChat.id,
          participants: oldChat.participants,
          lastMessage: oldChat.lastMessage,
          lastSenderId: oldChat.lastSenderId,
          lastTimestamp: oldChat.lastTimestamp,
          isSeen: oldChat.isSeen,
          unreadCount: oldChat.unreadCount,
          lastMessageStatus: MessageStatus.failed, // Mark failed
          lastMessageId: id,
          isDeleted: oldChat.isDeleted,
        );
        cachedChats[chatIndex] = newChat;
        await _hiveRepo.cacheAllConversations(cachedChats);
        if (Get.isRegistered<AllChatsController>()) {
          Get.find<AllChatsController>().chatList.assignAll(cachedChats);
        }
      }
    }
  }

  Future<void> deleteMessageForMe(MessageModel message) async {
    try {
      messages.removeWhere((m) => m.id == message.id);
      messages.refresh();
      await _chatRepo.deleteMessageForMe(
        chatId: chatId,
        messageId: message.id,
        userId: currentUserId,
      );
    } catch (e) {
      AppUtils.showToast(msg: 'Failed to delete message');
    }
  }

  Future<void> deleteMessageForEveryone(MessageModel message) async {
    try {
      if (message.senderId != currentUserId) return;
      await _syncService.deleteMessageForEveryone(
        chatId: chatId,
        messageId: message.id,
      );
    } catch (e) {
      AppUtils.showToast(msg: 'Failed to delete for everyone');
    }
  }

  Future<void> _notifyMessageDelivered(MessageModel message) async {
    await _syncService.markDelivered(
      chatId: chatId,
      messageId: message.id,
      currentUserId: currentUserId,
    );
  }

  Future<void> _notifyMessageRead(MessageModel message) async {
    await _syncService.markRead(
      chatId: chatId,
      messageId: message.id,
      currentUserId: currentUserId,
    );
  }

  void _subscribeToReceiverPresence() {
    _presenceSub?.cancel();
    _presenceSub = _userRepo.watchUserPresence(receiver.id!).listen((data) {
      final online = data['isOnline'] as bool? ?? false;
      receiverIsOnline.value = online;
      if (!online) {
        final raw = data['lastOnline'];
        final lastOnline = raw is int
            ? DateTime.fromMillisecondsSinceEpoch(raw)
            : null;
        receiverLastSeen.value = lastOnline != null
            ? AppUtils.formatChatTimestamp(lastOnline)
            : '';
      } else {
        receiverLastSeen.value = '';
      }
    });
  }

  void _subscribeToReceiverTyping() {
    _typingSub?.cancel();
    _typingSub = _userRepo
        .watchTypingStatus(chatId: chatId, userId: receiver.id!)
        .listen((typing) {
      receiverIsTyping.value = typing;
    });
  }

  void _onTextChanged() {
    final hasText = textController.text.trim().isNotEmpty;
    if (!hasText) {
    
      _clearMyTyping();
      return;
    }
  
    _userRepo.setTyping(chatId: chatId, userId: currentUserId, isTyping: true);
    _typingDebounce?.cancel();
    _typingDebounce = Timer(const Duration(seconds: 2), () {
      _userRepo.setTyping(
        chatId: chatId,
        userId: currentUserId,
        isTyping: false,
      );
    });
  }

  void _clearMyTyping() {
    _typingDebounce?.cancel();
    _userRepo.clearTyping(chatId: chatId, userId: currentUserId);
  }

  void _setupReadReceipts() {
    _chatRepo.getUnreadMessages(chatId, currentUserId).listen((snapshot) {
      if (snapshot.docs.isNotEmpty) {
        final unreadIds = snapshot.docs.map((doc) => doc.id).toList();
        _chatRepo.markMessagesAsReadBatch(
          chatId: chatId,
          currentUserId: currentUserId,
          messageIds: unreadIds,
        );
      }
    });
  }

  void _setupConnectivityMonitoring() {
    isOnline.value = _connectivity.isOnline;
    _connectivity.onOnline(() => isOnline.value = true);
    _connectivity.onOffline(() => isOnline.value = false);
  }

  // ── UI interactions ───────────────────────────────────────────────────────

  void toggleEmoji() {
    if (showEmoji.value)
      focusNode.requestFocus();
    else
      focusNode.unfocus();
    showEmoji.toggle();
  }

  Future<bool> onBackPress() {
    if (showEmoji.value) {
      showEmoji.value = false;
      return Future.value(false);
    }
    return Future.value(true);
  }

  StreamSubscription? _userProfileSub;

  Future<void> _fetchReceiverProfile() async {
    // Start by getting cached or direct data for immediate paint
    final userData = await _userRepo.getUserData(userid: receiver.id!);
    if (userData != null) {
      await _hiveRepo.cacheUser(userData);
      liveReceiverData.value = userData;
    }

    // Now subscribe exclusively to document changes (name, avatar, etc)
    _userProfileSub?.cancel();
    _userProfileSub = _userRepo.getUserStream(receiver.id!).listen((
      updatedUser,
    ) {
      if (updatedUser != null) {
        _hiveRepo.cacheUser(updatedUser);
        liveReceiverData.value = updatedUser;
        messages
            .refresh(); // Triggers UI to update timestamps/avatars in chat list
      }
    });
  }

  Future<void> _fetchSenderName() async {
    final cached = _hiveRepo.getCachedUser(currentUserId);
    if (cached != null) {
      senderName = cached.name;
      return;
    }
    final data = await _userRepo.getUserData(userid: currentUserId);
    senderName = data?.name ?? 'User';
  }

  void _sendNotification(String text) {
    final token = liveReceiverData.value?.pushToken;
    if (token != null) {
      PostNotificationService.sendNotification(
        receiverToken: token,
        senderName: senderName ?? 'User',
        messageText: text,
        extraData: {'type': 'chat', 'senderId': currentUserId},
      );
    }
  }

  @override
  void onClose() {
    _clearMyTyping();
    _messageSub?.cancel();
    _presenceSub?.cancel();
    _typingSub?.cancel();
    _typingDebounce?.cancel();
    _userProfileSub?.cancel();
    textController.removeListener(_onTextChanged);
    textController.dispose();
    scrollController.dispose();
    focusNode.dispose();
    super.onClose();
  }
}
