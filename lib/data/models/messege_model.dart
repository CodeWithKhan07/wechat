import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:hive/hive.dart';

import 'messege_status.dart';

part 'messege_model.g.dart';
// lib/data/models/messege_model.dart

@HiveType(typeId: 2)
class MessageModel extends HiveObject {
  @HiveField(0)
  final String id;
  @HiveField(1)
  final String senderId;
  @HiveField(2)
  final String text;
  @HiveField(3)
  final DateTime timestamp;
  @HiveField(4)
  final String type;
  @HiveField(5)
  final String? mediaUrl;
  @HiveField(6)
  final String? thumbnailUrl;
  @HiveField(7)
  final bool isRead;
  @HiveField(8)
  final MessageStatus status;
  @HiveField(9)
  final List<String> deletedBy; // Users who deleted this message locally
  @HiveField(10)
  final List<String> deliveredTo; // Users who received this message
  @HiveField(11)
  final List<String> readBy; // Users who read this message

  MessageModel({
    required this.id,
    required this.senderId,
    required this.text,
    required this.timestamp,
    this.type = 'text',
    this.mediaUrl,
    this.thumbnailUrl,
    this.isRead = false,
    this.status = MessageStatus.sent,
    this.deletedBy = const [],
    this.deliveredTo = const [],
    this.readBy = const [],
  });

  factory MessageModel.fromMap(Map<String, dynamic> map, {String? docId}) {
    return MessageModel(
      id: docId ?? map['id'] ?? '',
      senderId: map['senderId'] ?? '',
      text: map['text'] ?? '',
      timestamp: _parseDate(map['timestamp']),
      type: map['type'] ?? 'text',
      mediaUrl: map['mediaUrl'],
      thumbnailUrl: map['thumbnailUrl'],
      isRead: map['isRead'] ?? false,
      status: _parseStatus(map['status']),
      deletedBy: List<String>.from(map['deletedBy'] ?? []),
      deliveredTo: List<String>.from(map['deliveredTo'] ?? []),
      readBy: List<String>.from(map['readBy'] ?? []),
    );
  }

  Map<String, dynamic> toMap() => {
    'senderId': senderId,
    'text': text,
    'timestamp': timestamp,
    'type': type,
    'mediaUrl': mediaUrl,
    'thumbnailUrl': thumbnailUrl,
    'isRead': isRead,
    'status': status.name,
    'deletedBy': deletedBy,
    'deliveredTo': deliveredTo,
    'readBy': readBy,
  };

  // Helper methods to check delivery/read status for specific users
  bool isDeliveredTo(String userId) => deliveredTo.contains(userId);
  bool isReadBy(String userId) => readBy.contains(userId);
  bool isDeletedBy(String userId) => deletedBy.contains(userId);

  // Create a copy with updated fields
  MessageModel copyWith({
    String? id,
    String? senderId,
    String? text,
    DateTime? timestamp,
    String? type,
    String? mediaUrl,
    String? thumbnailUrl,
    bool? isRead,
    MessageStatus? status,
    List<String>? deletedBy,
    List<String>? deliveredTo,
    List<String>? readBy,
  }) {
    return MessageModel(
      id: id ?? this.id,
      senderId: senderId ?? this.senderId,
      text: text ?? this.text,
      timestamp: timestamp ?? this.timestamp,
      type: type ?? this.type,
      mediaUrl: mediaUrl ?? this.mediaUrl,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      isRead: isRead ?? this.isRead,
      status: status ?? this.status,
      deletedBy: deletedBy ?? this.deletedBy,
      deliveredTo: deliveredTo ?? this.deliveredTo,
      readBy: readBy ?? this.readBy,
    );
  }

  static DateTime _parseDate(dynamic date) {
    if (date is Timestamp) return date.toDate();
    if (date is DateTime) return date;
    return DateTime.now();
  }

  static MessageStatus _parseStatus(String? status) {
    return MessageStatus.values.firstWhere(
      (e) => e.name == status,
      orElse: () => MessageStatus.sent,
    );
  }
}
