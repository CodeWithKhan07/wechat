import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../database/local_database/hive_repository.dart';
import '../models/chat_model.dart';
import '../models/messege_model.dart';

/// Bidirectional sync service between Hive and Firebase
/// Ensures data consistency across both local and cloud databases
class HiveFirebaseSyncService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final HiveRepository _hiveRepo;

  StreamSubscription? _chatSyncSub;
  StreamSubscription? _messageSyncSub;

  HiveFirebaseSyncService({required HiveRepository hiveRepo})
    : _hiveRepo = hiveRepo;

  /// Initialize bidirectional sync for conversations
  void syncConversations(String userId) {
    _chatSyncSub?.cancel();
    _chatSyncSub = _firestore
        .collection('conversations')
        .where('participants', arrayContains: userId)
        .snapshots()
        .listen((snapshot) {
          try {
            final conversations = <ChatModel>[];
            for (final doc in snapshot.docs) {
              final data = doc.data();
              final isDeleted = data['isDeleted_$userId'] ?? false;

              // Don't cache conversations marked as deleted by this user
              if (!isDeleted) {
                conversations.add(
                  ChatModel.fromMap(
                    data..['id'] = doc.id,
                    currentUserId: userId,
                  ),
                );
              }
            }

            // Update Hive cache
            _hiveRepo.cacheAllConversations(conversations);
            debugPrint(
              '[Sync] Synced ${conversations.length} conversations to Hive',
            );
          } catch (e) {
            debugPrint('[Sync] Error syncing conversations: $e');
          }
        }, onError: (e) => debugPrint('[Sync] Conversation stream error: $e'));
  }

  /// Initialize bidirectional sync for messages in a specific chat
  void syncMessages({
    required String chatId,
    required String currentUserId,
    required String receiverId,
  }) {
    _messageSyncSub?.cancel();
    _messageSyncSub = _firestore
        .collection('conversations')
        .doc(chatId)
        .collection('messages')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .listen((snapshot) {
          try {
            final messages = <MessageModel>[];

            for (final doc in snapshot.docs) {
              final message = MessageModel.fromMap(doc.data(), docId: doc.id);

              // Only include messages not deleted by current user
              if (!message.isDeletedBy(currentUserId)) {
                messages.add(message);
              }
            }

            // Update Hive cache
            _hiveRepo.cacheMessages(chatId, messages);

            debugPrint(
              '[Sync] Synced ${messages.length} messages for chat $chatId',
            );
          } catch (e) {
            debugPrint('[Sync] Error syncing messages: $e');
          }
        }, onError: (e) => debugPrint('[Sync] Message stream error: $e'));
  }

  /// Mark message as delivered to recipient
  /// Updates both Firebase and local cache
  Future<void> markDelivered({
    required String chatId,
    required String messageId,
    required String currentUserId,
  }) async {
    try {
      // Update Firebase
      await _firestore
          .collection('conversations')
          .doc(chatId)
          .collection('messages')
          .doc(messageId)
          .update({
            'deliveredTo': FieldValue.arrayUnion([currentUserId]),
            'status': 'delivered',
          });

      // Update Hive cache
      _updateMessageInCache(
        chatId: chatId,
        messageId: messageId,
        updateFn: (msg) => msg.copyWith(
          deliveredTo: [...msg.deliveredTo, currentUserId],
          status: msg.status.name == 'sent' ? msg.status : msg.status,
        ),
      );

      debugPrint('[Sync] Marked message $messageId as delivered');
    } catch (e) {
      debugPrint('[Sync] Error marking delivered: $e');
    }
  }

  Future<void> markRead({
    required String chatId,
    required String messageId,
    required String currentUserId,
  }) async {
    try {
      await _firestore
          .collection('conversations')
          .doc(chatId)
          .collection('messages')
          .doc(messageId)
          .update({
            'readBy': FieldValue.arrayUnion([currentUserId]),
            'isRead': true,
            'status': 'read',
          });

      // Update Hive cache
      _updateMessageInCache(
        chatId: chatId,
        messageId: messageId,
        updateFn: (msg) => msg.copyWith(
          readBy: [...msg.readBy, currentUserId],
          isRead: true,
          status: msg.status,
        ),
      );

      debugPrint('[Sync] Marked message $messageId as read');
    } catch (e) {
      debugPrint('[Sync] Error marking read: $e');
    }
  }

  /// Delete message for current user (WhatsApp style)
  /// Other users still see the message
  Future<void> deleteMessageForMe({
    required String chatId,
    required String messageId,
    required String currentUserId,
  }) async {
    try {
      // Update Firebase
      await _firestore
          .collection('conversations')
          .doc(chatId)
          .collection('messages')
          .doc(messageId)
          .update({
            'deletedBy': FieldValue.arrayUnion([currentUserId]),
          });

      // Remove from Hive cache (don't show to user)
      await _hiveRepo.removeMessageFromCache(chatId, messageId);

      debugPrint(
        '[Sync] Marked message $messageId as deleted for user $currentUserId',
      );
    } catch (e) {
      debugPrint('[Sync] Error deleting message for me: $e');
    }
  }

  /// Delete message for everyone (sender only)
  Future<void> deleteMessageForEveryone({
    required String chatId,
    required String messageId,
  }) async {
    try {
      // Update Firebase
      await _firestore
          .collection('conversations')
          .doc(chatId)
          .collection('messages')
          .doc(messageId)
          .update({
            'text': '[This message was deleted]',
            'mediaUrl': null,
            'thumbnailUrl': null,
            'isDeleted': true,
            'type': 'text',
          });

      // Update Hive cache
      _updateMessageInCache(
        chatId: chatId,
        messageId: messageId,
        updateFn: (msg) => msg.copyWith(
          text: '[This message was deleted]',
          mediaUrl: null,
          thumbnailUrl: null,
          type: 'text',
        ),
      );

      debugPrint('[Sync] Deleted message $messageId for everyone');
    } catch (e) {
      debugPrint('[Sync] Error deleting message for everyone: $e');
    }
  }

  /// Helper: Update a message in local cache
  void _updateMessageInCache({
    required String chatId,
    required String messageId,
    required MessageModel Function(MessageModel) updateFn,
  }) {
    try {
      final cached = _hiveRepo.getCachedMessages(chatId);
      final index = cached.indexWhere((m) => m.id == messageId);

      if (index != -1) {
        final updated = updateFn(cached[index]);
        final newCached = [...cached];
        newCached[index] = updated;
        _hiveRepo.cacheMessages(chatId, newCached);
      }
    } catch (e) {
      debugPrint('[Sync] Error updating message in cache: $e');
    }
  }

  /// Force sync: Pull all data from Firebase and update Hive
  Future<void> forceSyncData({required String userId}) async {
    try {
      debugPrint('[Sync] Starting force sync for user $userId');

      final chatSnapshot = await _firestore
          .collection('conversations')
          .where('participants', arrayContains: userId)
          .get();

      final conversations = <ChatModel>[];
      for (final doc in chatSnapshot.docs) {
        final data = doc.data();
        final isDeleted = data['isDeleted_$userId'] ?? false;

        if (!isDeleted) {
          conversations.add(
            ChatModel.fromMap(data..['id'] = doc.id, currentUserId: userId),
          );
        }
      }

      await _hiveRepo.cacheAllConversations(conversations);

      // Sync messages for each conversation
      for (final chat in conversations) {
        await _syncChatMessages(chatId: chat.id, currentUserId: userId);
      }

      debugPrint('[Sync] Force sync completed');
    } catch (e) {
      debugPrint('[Sync] Error during force sync: $e');
      rethrow;
    }
  }

  /// Helper: Sync all messages for a specific chat
  Future<void> _syncChatMessages({
    required String chatId,
    required String currentUserId,
  }) async {
    try {
      final messageSnapshot = await _firestore
          .collection('conversations')
          .doc(chatId)
          .collection('messages')
          .orderBy('timestamp', descending: true)
          .limit(100) // Limit to most recent 100
          .get();

      final messages = <MessageModel>[];
      for (final doc in messageSnapshot.docs) {
        final message = MessageModel.fromMap(doc.data(), docId: doc.id);

        // Only cache messages not deleted by current user
        if (!message.isDeletedBy(currentUserId)) {
          messages.add(message);
        }
      }

      await _hiveRepo.cacheMessages(chatId, messages);
    } catch (e) {
      debugPrint('[Sync] Error syncing chat messages: $e');
    }
  }

  /// Cleanup: Stop all syncing subscriptions
  void stopSync() {
    _chatSyncSub?.cancel();
    _messageSyncSub?.cancel();
    debugPrint('[Sync] All subscriptions cancelled');
  }
}
