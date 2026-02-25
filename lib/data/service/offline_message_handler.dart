import 'package:flutter/foundation.dart';
import 'package:wechat/data/Chat/repository/chat_repository.dart';
import 'package:wechat/data/models/messege_model.dart';
import 'package:wechat/data/service/message_queue_service.dart';
import 'package:wechat/services/connectivity_service.dart';

/// Singleton that handles send-with-offline-fallback and auto-retry.
///
/// The receiverId is encoded in the Hive queue key as
/// `{senderId}_{receiverId}_{timestamp_ms}` so it is available after a
/// cold restart — no in-memory map is required.
class OfflineMessageHandler {
  static final OfflineMessageHandler _instance =
      OfflineMessageHandler._internal();

  final ChatRepository _chatRepo;
  final MessageQueueService _queueService = MessageQueueService();
  final ConnectivityService _connectivityService = ConnectivityService();

  bool _isRetrying = false;

  // Rate-limit configuration
  static const int _delayBetweenMessagesMs = 500;
  static const int _batchSize = 5;
  static const int _delayBetweenBatchesMs = 1000;

  OfflineMessageHandler._internal() : _chatRepo = ChatRepository();

  factory OfflineMessageHandler() => _instance;

  Future<void> init() async {
    await MessageQueueService.init();
    await _connectivityService.init();
    _connectivityService.onOnline(_retryQueuedMessages);
    debugPrint('[OfflineHandler] Initialized');
  }

  Future<void> sendMessageWithOfflineSupport({
    required String receiverId,
    required MessageModel message,
  }) async {
    if (_connectivityService.isOffline) {
      debugPrint('[OfflineHandler] Offline — queueing message');
      await _queueService.enqueueMessage(receiverId, message);
      return;
    }
    try {
      debugPrint('[OfflineHandler] Online — sending message');
      await _chatRepo.sendMessage(receiverId, message);
    } catch (e) {
      debugPrint('[OfflineHandler] Send failed: $e — queueing for retry');
      await _queueService.enqueueMessage(receiverId, message);
      rethrow;
    }
  }

  Future<void> _retryQueuedMessages() async {
    if (_isRetrying) {
      debugPrint('[OfflineHandler] Already retrying — skipping');
      return;
    }
    _isRetrying = true;
    debugPrint('[OfflineHandler] Retrying queued messages…');

    try {
      final queued = await _queueService.getQueuedMessages();
      debugPrint('[OfflineHandler] ${queued.length} messages in queue');
      if (queued.isEmpty) return;

      for (int i = 0; i < queued.length; i += _batchSize) {
        final batchEnd = (i + _batchSize).clamp(0, queued.length);
        final batch = queued.sublist(i, batchEnd);

        debugPrint(
          '[OfflineHandler] Batch ${(i ~/ _batchSize) + 1}: messages ${i + 1}–$batchEnd',
        );

        for (final entry in batch) {
          final key = entry.key;
          final message = entry.value;

          // Parse receiverId from key: senderId_receiverId_timestamp
          final receiverId = _receiverIdFromKey(key);
          if (receiverId.isEmpty) {
            debugPrint('[OfflineHandler] Cannot parse receiverId from $key — dropping');
            await _queueService.removeFromQueue(key);
            continue;
          }

          try {
            await _chatRepo.sendMessage(receiverId, message);
            await _queueService.removeFromQueue(key);
            debugPrint('[OfflineHandler] Sent & removed: $key');
          } catch (e) {
            debugPrint('[OfflineHandler] Retry failed for $key: $e');
          }

          if (entry != batch.last) {
            await Future.delayed(
              const Duration(milliseconds: _delayBetweenMessagesMs),
            );
          }
        }

        if (batchEnd < queued.length) {
          debugPrint('[OfflineHandler] Waiting before next batch…');
          await Future.delayed(
            const Duration(milliseconds: _delayBetweenBatchesMs),
          );
        }
      }
    } finally {
      _isRetrying = false;
      debugPrint('[OfflineHandler] Retry attempt complete');
    }
  }

  /// Extracts the receiverId from the encoded key.
  /// Key format: `{senderId}_{receiverId}_{timestamp_ms}`
  /// senderId and receiverId are Firebase UIDs (no underscores), so splitting
  /// by '_' and taking index 1 is safe.
  String _receiverIdFromKey(String key) {
    try {
      final parts = key.split('_');
      return parts.length >= 2 ? parts[1] : '';
    } catch (_) {
      return '';
    }
  }

  Future<int> getQueueSize() => _queueService.getQueueSize();

  Future<void> retryNow() async {
    if (_connectivityService.isOnline) {
      await _retryQueuedMessages();
    } else {
      debugPrint('[OfflineHandler] Cannot retry — device is offline');
    }
  }

  bool get isOnline => _connectivityService.isOnline;
  bool get isOffline => _connectivityService.isOffline;
}
