import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../../models/chat_model.dart';
import '../../models/messege_model.dart';
import '../../models/messege_status.dart';
import '../../models/user_model.dart';

class HiveRepository {
  static const String _userBox = 'users_box';
  static const String _chatBox = 'chats_box';
  static const String _messageBox = 'messages_cache';

  static Future<void> init() async {
    await Hive.initFlutter();
    if (!Hive.isAdapterRegistered(1))
      Hive.registerAdapter(MessageStatusAdapter());
    if (!Hive.isAdapterRegistered(2))
      Hive.registerAdapter(MessageModelAdapter());
    if (!Hive.isAdapterRegistered(3)) Hive.registerAdapter(UserModelAdapter());
    if (!Hive.isAdapterRegistered(0)) Hive.registerAdapter(ChatModelAdapter());

    await Hive.openBox<UserModel>(_userBox);
    await Hive.openBox<ChatModel>(_chatBox);
    await Hive.openBox<List>(_messageBox);
  }

  Future<void> cacheAllConversations(List<ChatModel> conversations) async {
    try {
      final box = Hive.box<ChatModel>(_chatBox);
      // FIX: Clear the box entirely to ensure no stale data remains from deletions.
      await box.clear();
      // Create a map of the fresh data from Firebase.
      final Map<String, ChatModel> chatMap = {
        for (var chat in conversations) chat.id: chat,
      };
      // Put all the fresh data back into the now-empty box.
      await box.putAll(chatMap);
    } catch (e) {
      debugPrint('Error caching conversations: $e');
    }
  }

  List<ChatModel> getCachedConversations() {
    final box = Hive.box<ChatModel>(_chatBox);
    List<ChatModel> chats = box.values.toList();
    chats.sort((a, b) => b.lastTimestamp.compareTo(a.lastTimestamp));
    return chats;
  }

  Future<void> deleteChat(String chatId) async {
    await Hive.box<ChatModel>(_chatBox).delete(chatId);
    await Hive.box<List>(_messageBox).delete(chatId);
  }

  Future<void> cacheMessages(String chatId, List<MessageModel> messages) async {
    await Hive.box<List>(_messageBox).put(chatId, messages);
  }

  List<MessageModel> getCachedMessages(String chatId) {
    final list = Hive.box<List>(_messageBox).get(chatId);
    return list != null ? List<MessageModel>.from(list) : [];
  }

  Future<void> removeMessageFromCache(String chatId, String messageId) async {
    final box = Hive.box<List>(_messageBox);
    final currentMessages = box.get(chatId);
    if (currentMessages != null) {
      final updatedList = List<MessageModel>.from(currentMessages)
        ..removeWhere((m) => m.id == messageId);
      await box.put(chatId, updatedList);
    }
  }

  Future<void> cacheUser(UserModel user) async =>
      await Hive.box<UserModel>(_userBox).put(user.id, user);

  UserModel? getCachedUser(String userId) =>
      Hive.box<UserModel>(_userBox).get(userId);

  Future<void> clearCache() async {
    await Hive.box<UserModel>(_userBox).clear();
    await Hive.box<ChatModel>(_chatBox).clear();
    await Hive.box<List>(_messageBox).clear();
  }
}
