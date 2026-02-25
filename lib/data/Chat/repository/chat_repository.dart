import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../../models/messege_model.dart';
import '../../models/messege_status.dart';

class ChatRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // --- Helper: Generate consistent Chat ID ---
  String getConversationId(String u1, String u2) {
    return u1.hashCode <= u2.hashCode ? '${u1}_$u2' : '${u2}_$u1';
  }

  // --- Conversations List (AllChatsController) ---
  Stream<QuerySnapshot<Map<String, dynamic>>> getConversations(String userId) {
    return _firestore
        .collection('conversations')
        .where('participants', arrayContains: userId)
        .orderBy('lastTimestamp', descending: true)
        .snapshots();
  }

  // --- Initial Message Stream (ActiveChatController) ---
  Stream<QuerySnapshot<Map<String, dynamic>>> getMessagesStream({
    required String currentUserId,
    required String receiverId,
    required int limit,
    DateTime? clearedAt,
  }) {
    final chatId = getConversationId(currentUserId, receiverId);
    Query<Map<String, dynamic>> query = _firestore
        .collection('conversations')
        .doc(chatId)
        .collection('messages')
        .orderBy('timestamp', descending: true);

    // If chat was cleared, only listen to messages after that timestamp
    if (clearedAt != null) {
      query = query.where('timestamp', isGreaterThan: clearedAt);
    }

    return query.limit(limit).snapshots();
  }

  // --- Pagination Logic (Load More) ---
  Future<QuerySnapshot<Map<String, dynamic>>> getMoreMessages({
    required String currentUserId,
    required String receiverId,
    required DocumentSnapshot lastDoc,
    required int limit,
    DateTime? clearedAt,
  }) async {
    final chatId = getConversationId(currentUserId, receiverId);
    Query<Map<String, dynamic>> query = _firestore
        .collection('conversations')
        .doc(chatId)
        .collection('messages')
        .orderBy('timestamp', descending: true)
        .startAfterDocument(lastDoc);

    if (clearedAt != null) {
      query = query.where('timestamp', isGreaterThan: clearedAt);
    }

    return await query.limit(limit).get();
  }

  // --- Deletion Logic (WhatsApp Style) ---

  /// Delete message for current user only - other user still sees it
  Future<void> deleteMessageForMe({
    required String chatId,
    required String messageId,
    required String userId,
  }) async {
    await _firestore
        .collection('conversations')
        .doc(chatId)
        .collection('messages')
        .doc(messageId)
        .update({
          'deletedBy': FieldValue.arrayUnion([userId]),
        });
  }

  /// Delete message for everyone (only sender can do this)
  Future<void> deleteMessageForEveryone({
    required String chatId,
    required String messageId,
  }) async {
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
        });
  }

  Future<void> deleteChat(String chatId, String userId) async {
    await _firestore.collection('conversations').doc(chatId).update({
      'isDeleted_$userId': true,
      'clearedAt_$userId': FieldValue.serverTimestamp(),
      'unreadCount_$userId': 0,
    });
  }

  // --- Chat Metadata Helpers ---

  Future<DateTime?> getChatClearedAt(String chatId, String userId) async {
    final doc = await _firestore.collection('conversations').doc(chatId).get();
    if (doc.exists) {
      final data = doc.data();
      final ts = data?['clearedAt_$userId'];
      if (ts is Timestamp) return ts.toDate();
    }
    return null;
  }

  // --- Delivery & Read Status Logic ---

  /// Mark message as delivered to specific user using a transaction to prevent race conditions
  Future<void> markMessageAsDelivered({
    required String chatId,
    required String messageId,
    required String userId,
  }) async {
    final chatRef = _firestore.collection('conversations').doc(chatId);
    final msgRef = chatRef.collection('messages').doc(messageId);

    await _firestore.runTransaction((transaction) async {
      // 1. Read context first to satisfy Firestore transaction rules
      final chatSnapshot = await transaction.get(chatRef);
      
      // 2. Update the message itself
      transaction.update(msgRef, {
        'deliveredTo': FieldValue.arrayUnion([userId]),
        'status': 'delivered',
      });

      // 3. Only update the conversation's master status if this message is ACTUALLY the last message
      if (chatSnapshot.exists && chatSnapshot.data()?['lastMessageId'] == messageId) {
        transaction.update(chatRef, {'lastMessageStatus': 'delivered'});
      }
    });
  }

  /// Mark message as read by specific user using a transaction
  Future<void> markMessageAsRead({
    required String chatId,
    required String messageId,
    required String userId,
  }) async {
    final chatRef = _firestore.collection('conversations').doc(chatId);
    final msgRef = chatRef.collection('messages').doc(messageId);

    await _firestore.runTransaction((transaction) async {
      // 1. Read context first
      final chatSnapshot = await transaction.get(chatRef);
      
      // 2. Update the message itself
      transaction.update(msgRef, {
        'readBy': FieldValue.arrayUnion([userId]),
        'status': 'read',
        'isRead': true,
      });

      // 3. Check if we should update the conversation document
      if (chatSnapshot.exists) {
        final data = chatSnapshot.data()!;
        final updates = <String, dynamic>{};
        
        if (data['lastMessageId'] == messageId) {
          updates['lastMessageStatus'] = 'read';
        }

        if (updates.isNotEmpty) {
           transaction.update(chatRef, updates);
        }
      }
    });
  }

  /// NEW: Batch process multiple explicitly known read receipts directly 
  /// without double fetching from the repository.
  Future<void> markMessagesAsReadBatch({
    required String chatId,
    required String currentUserId,
    required List<String> messageIds,
  }) async {
    if (messageIds.isEmpty) return;

    final chatRef = _firestore.collection('conversations').doc(chatId);
    
    await _firestore.runTransaction((transaction) async {
      final chatSnapshot = await transaction.get(chatRef);
      
      for (final msgId in messageIds) {
        final msgRef = chatRef.collection('messages').doc(msgId);
        transaction.update(msgRef, {
          'readBy': FieldValue.arrayUnion([currentUserId]),
          'isRead': true,
          'status': 'read',
        });
      }

      if (chatSnapshot.exists) {
        final data = chatSnapshot.data()!;
        final updates = <String, dynamic>{};
        
        if (data['lastSenderId'] != currentUserId) {
          updates['isSeen'] = true;
          updates['unreadCount_$currentUserId'] = 0;
          updates['lastMessageStatus'] = 'read';
        } else {
          updates['unreadCount_$currentUserId'] = 0;
        }

        transaction.update(chatRef, updates);
      }
    });
  }

  /// Mark all messages as read and update unread count
  Future<void> markAsRead(String currentUserId, String otherUserId) async {
    final chatId = getConversationId(currentUserId, otherUserId);
    final chatRef = _firestore.collection('conversations').doc(chatId);

    final chatDoc = await chatRef.get();
    if (!chatDoc.exists) return;

    final batch = _firestore.batch();
    final chatData = chatDoc.data()!;

    // FIX: Only update isSeen if the current user is NOT the last sender
    if (chatData['lastSenderId'] != currentUserId) {
      batch.update(chatRef, {
        'isSeen': true, 
        'unreadCount_$currentUserId': 0,
        'lastMessageStatus': 'read',
      });
    } else {
      batch.update(chatRef, {'unreadCount_$currentUserId': 0});
    }

    // Mark specific messages as read
    final unread = await chatRef
        .collection('messages')
        .where('senderId', isEqualTo: otherUserId)
        .where('isRead', isEqualTo: false)
        .get();

    for (var doc in unread.docs) {
      batch.update(doc.reference, {
        'readBy': FieldValue.arrayUnion([currentUserId]),
        'isRead': true,
        'status': 'read',
      });
    }
    await batch.commit();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getUnreadMessages(
    String chatId,
    String userId,
  ) {
    return _firestore
        .collection('conversations')
        .doc(chatId)
        .collection('messages')
        .where('senderId', isNotEqualTo: userId)
        .where('isRead', isEqualTo: false)
        .snapshots();
  }

  // --- Sending Logic ---

  Future<void> sendMessage(String receiverId, MessageModel message) async {
    final chatId = getConversationId(message.senderId, receiverId);
    final batch = _firestore.batch();

    final chatRef = _firestore.collection('conversations').doc(chatId);
    final msgRef = chatRef.collection('messages').doc(message.id);
    final data = message.toMap();
    data['status'] = MessageStatus.sent.name;
    data['isRead'] = false;
    batch.set(msgRef, data);
    batch.set(chatRef, {
      'participants': FieldValue.arrayUnion([message.senderId, receiverId]),
      'isDeleted_$receiverId': false,
      'isDeleted_${message.senderId}': false,
      'lastMessage': message.type == 'text' ? message.text : 'Media attachment',
      'lastTimestamp': FieldValue.serverTimestamp(),
      'lastSenderId': message.senderId,
      'unreadCount_$receiverId': FieldValue.increment(1),
      'isSeen': false, 
      'lastMessageStatus': MessageStatus.sent.name, 
      'lastMessageId': message.id, // NEW: Track exactly which message this metadata belongs to
    }, SetOptions(merge: true));

    await batch.commit();
  }

  Future<void> updateMessageStatus({
    required String chatId,
    required String messageId,
    required MessageStatus status,
  }) async {
    try {
      await _firestore
          .collection('conversations')
          .doc(chatId)
          .collection('messages')
          .doc(messageId)
          .update({'status': status.name});
    } catch (e) {
      debugPrint('Error updating message status: $e');
    }
  }
}
