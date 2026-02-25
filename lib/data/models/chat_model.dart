import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:hive/hive.dart';

import 'messege_status.dart';

part 'chat_model.g.dart';

@HiveType(typeId: 0)
class ChatModel extends HiveObject {
  @HiveField(0)
  final String id;
  @HiveField(1)
  final List<String> participants;
  @HiveField(2)
  final String lastMessage;
  @HiveField(3)
  final String lastSenderId;
  @HiveField(4)
  final DateTime lastTimestamp;
  @HiveField(5)
  final bool isSeen;
  @HiveField(6)
  final int unreadCount;
  @HiveField(7)
  final MessageStatus? lastMessageStatus;
  @HiveField(8)
  final String? lastMessageId;
  final bool isDeleted;

  ChatModel({
    required this.id,
    required this.participants,
    this.lastMessage = '',
    this.lastSenderId = '',
    required this.lastTimestamp,
    this.isSeen = false,
    this.unreadCount = 0,
    this.lastMessageStatus,
    this.lastMessageId,
    this.isDeleted = false,
  });

  factory ChatModel.fromMap(
    Map<String, dynamic> map, {
    String? docId,
    String? currentUserId,
  }) {
    int unread = 0;
    bool deleted = false;

    if (currentUserId != null) {
      unread = (map['unreadCount_$currentUserId'] as num?)?.toInt() ?? 0;
      deleted = map['isDeleted_$currentUserId'] ?? false;
    }

    MessageStatus? status;
    if (map['lastMessageStatus'] != null) {
      status = MessageStatus.values.firstWhere(
        (e) => e.name == map['lastMessageStatus'],
        orElse: () => MessageStatus
            .sent, // Fallback if name is unrecognized, but only if the map had *some* value
      );
    }

    return ChatModel(
      id: docId ?? map['id'] ?? '',
      participants: List<String>.from(map['participants'] ?? []),
      lastMessage: map['lastMessage'] ?? '',
      lastSenderId: map['lastSenderId'] ?? '',
      lastTimestamp: _convertToDateTime(map['lastTimestamp']),
      isSeen: map['isSeen'] ?? false,
      unreadCount: unread,
      lastMessageStatus: status,
      lastMessageId: map['lastMessageId'],
      isDeleted: deleted,
    );
  }

  static DateTime _convertToDateTime(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value) ?? DateTime.now();
    return DateTime.now();
  }
}
