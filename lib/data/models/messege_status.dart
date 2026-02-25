import 'package:hive/hive.dart';

part 'messege_status.g.dart';

@HiveType(typeId: 1)
enum MessageStatus {
  @HiveField(0)
  sending,
  @HiveField(1)
  sent,
  @HiveField(2)
  failed,
  @HiveField(3)
  pending, // Offline - waiting to be sent when online
  @HiveField(4)
  delivered, // Message reached the server and recipient's device
  @HiveField(5)
  read, // Message was read by recipient
}

extension MessageStatusExtension on MessageStatus {
  bool get isSent => this == MessageStatus.sent;
  bool get isDelivered => this == MessageStatus.delivered;
  bool get isRead => this == MessageStatus.read;
  bool get isFailed => this == MessageStatus.failed;
  bool get isPending => this == MessageStatus.pending;
  bool get isSending => this == MessageStatus.sending;
}
