import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';

import '../models/messege_model.dart';

/// Persistent offline message queue backed by Hive.
///
/// Key format: `{senderId}_{receiverId}_{timestamp_ms}`
/// The receiverId is embedded in the key so it survives app restarts —
/// no in-memory map needed.
class MessageQueueService {
  static const String _queueBox = 'message_queue';

  static Future<void> init() async {
    if (!Hive.isBoxOpen(_queueBox)) {
      await Hive.openBox<MessageModel>(_queueBox);
    }
  }

  /// Add a message to the persistent queue.
  Future<void> enqueueMessage(String receiverId, MessageModel message) async {
    try {
      final box = Hive.box<MessageModel>(_queueBox);
      final key =
          '${message.senderId}_${receiverId}_${message.timestamp.millisecondsSinceEpoch}';
      await box.put(key, message);
      debugPrint('[MessageQueue] Queued: $key');
    } catch (e) {
      debugPrint('[MessageQueue] Error enqueueing: $e');
    }
  }

  /// Returns all queued messages as (key, message) pairs.
  Future<List<MapEntry<String, MessageModel>>> getQueuedMessages() async {
    try {
      final box = Hive.box<MessageModel>(_queueBox);
      return box.toMap().entries.cast<MapEntry<String, MessageModel>>().toList();
    } catch (e) {
      debugPrint('[MessageQueue] Error reading queue: $e');
      return [];
    }
  }

  Future<void> removeFromQueue(String key) async {
    try {
      await Hive.box<MessageModel>(_queueBox).delete(key);
      debugPrint('[MessageQueue] Removed: $key');
    } catch (e) {
      debugPrint('[MessageQueue] Error removing: $e');
    }
  }

  Future<void> clearQueue() async {
    try {
      await Hive.box<MessageModel>(_queueBox).clear();
      debugPrint('[MessageQueue] Cleared');
    } catch (e) {
      debugPrint('[MessageQueue] Error clearing queue: $e');
    }
  }

  Future<int> getQueueSize() async {
    try {
      return Hive.box<MessageModel>(_queueBox).length;
    } catch (e) {
      debugPrint('[MessageQueue] Error getting size: $e');
      return 0;
    }
  }
}
