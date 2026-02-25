import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../utils/app_utils.dart';
import '../models/messege_model.dart';
import '../models/messege_status.dart';

/// Extension for MessageModel to provide UI helpers
extension MessageUIExtension on MessageModel {
  /// Get the appropriate icon and color for message delivery status
  /// Returns (icon, color) tuple
  (IconData icon, Color color) getStatusIndicator(
    String currentUserId, {
    Color defaultColor = const Color(0xFF999999),
    Color sentColor = const Color(0xFF999999),
    Color deliveredColor = const Color(0xFFB3B3B3),
    Color readColor = const Color(0xFF0084FF),
  }) {
    // Only show status for sent messages
    if (senderId != currentUserId) {
      return (Icons.check, Colors.transparent);
    }

    switch (status) {
      case MessageStatus.read:
        return (Icons.done_all, readColor);
      case MessageStatus.delivered:
        return (Icons.done_all, deliveredColor);
      case MessageStatus.sent:
        return (Icons.done, sentColor);
      case MessageStatus.sending:
      case MessageStatus.pending:
        return (Icons.schedule, defaultColor);
      case MessageStatus.failed:
        return (Icons.error_outline, Colors.red);
    }
  }

  /// Get status text for display
  String getStatusText() {
    switch (status) {
      case MessageStatus.read:
        return 'Read';
      case MessageStatus.delivered:
        return 'Delivered';
      case MessageStatus.sent:
        return 'Sent';
      case MessageStatus.sending:
        return 'Sending...';
      case MessageStatus.pending:
        return 'Pending';
      case MessageStatus.failed:
        return 'Failed';
    }
  }

  /// Check if message can be deleted for me
  bool canDeleteForMe() => true; // Anyone can delete for themselves

  /// Check if message can be deleted for everyone (only sender)
  bool canDeleteForEveryone(String currentUserId) => senderId == currentUserId;

  /// Check if message is visible for current user
  bool isVisibleFor(String userId) => !isDeletedBy(userId);

  /// Format timestamp for display
  String formatTime() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final msgDay = DateTime(timestamp.year, timestamp.month, timestamp.day);

    if (msgDay == today) {
      final hour = timestamp.hour.toString().padLeft(2, '0');
      final minute = timestamp.minute.toString().padLeft(2, '0');
      return '$hour:$minute';
    } else if (msgDay == yesterday) {
      return 'Yesterday';
    } else if (now.difference(timestamp).inDays < 7) {
      const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
      return days[timestamp.weekday - 1];
    } else {
      return '${timestamp.day}/${timestamp.month}/${timestamp.year}';
    }
  }

  /// Check if message is recently deleted (within last minute)
  bool isRecentlyDeleted() =>
      DateTime.now().difference(timestamp).inMinutes < 1;
}

/// Helper for displaying blue ticks
class DeliveryStatusWidget extends StatelessWidget {
  final MessageModel message;
  final String currentUserId;
  final Color sentColor;
  final Color deliveredColor;
  final Color readColor;
  final double size;

  const DeliveryStatusWidget({
    super.key,
    required this.message,
    required this.currentUserId,
    this.sentColor = const Color(0xFF999999),
    this.deliveredColor = const Color(0xFFB3B3B3),
    this.readColor = const Color(0xFF0084FF),
    this.size = 14.0,
  });

  @override
  Widget build(BuildContext context) {
    // Don't show status for received messages
    if (message.senderId != currentUserId) {
      return SizedBox.shrink();
    }

    final (icon, color) = message.getStatusIndicator(
      currentUserId,
      sentColor: sentColor,
      deliveredColor: deliveredColor,
      readColor: readColor,
    );

    return Icon(icon, size: size, color: color);
  }
}

/// Context menu for message deletion
class MessageContextMenu extends StatelessWidget {
  final MessageModel message;
  final String currentUserId;
  final VoidCallback? onDeleteForMe;
  final VoidCallback? onDeleteForEveryone;

  const MessageContextMenu({
    super.key,
    required this.message,
    required this.currentUserId,
    this.onDeleteForMe,
    this.onDeleteForEveryone,
  });

  @override
  Widget build(BuildContext context) {
    // Check sender logic
    final bool isMe = message.senderId == currentUserId;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Visual "Grabber" handle
          Container(
            width: 45,
            height: 5,
            decoration: BoxDecoration(
              color: const Color(0xFFF3F6F9),
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          const SizedBox(height: 25),

          // --- COPY ACTION ---
          _buildMenuTile(
            icon: Icons.copy_all_rounded,
            title: "Copy Text",
            onTap: () {
              Clipboard.setData(ClipboardData(text: message.text));
              Get.back();
              AppUtils.showToast(msg: "Copied to clipboard");
            },
          ),

          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Divider(height: 1, color: Color(0xFFF3F6F9)),
          ),

          // --- DELETE FOR ME ---
          _buildMenuTile(
            icon: Icons.delete_outline_rounded,
            title: "Delete for me",
            onTap: () {
              Get.back();
              onDeleteForMe?.call();
            },
          ),

          // --- DELETE FOR EVERYONE ---
          // Logic: Only show if I am the sender
          if (isMe) ...[
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Divider(height: 1, color: Color(0xFFF3F6F9)),
            ),
            _buildMenuTile(
              icon: Icons.auto_delete_outlined,
              title: "Delete for everyone",
              textColor: Colors.redAccent,
              iconColor: Colors.redAccent,
              onTap: () {
                Get.back();
                onDeleteForEveryone?.call();
              },
            ),
          ],

          const SizedBox(height: 15),
        ],
      ),
    );
  }

  Widget _buildMenuTile({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    Color textColor = const Color(0xFF1B202D),
    Color iconColor = const Color(0xFF377DFF),
  }) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 25, vertical: 4),
      leading: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: iconColor.withOpacity(0.08),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: iconColor, size: 22),
      ),
      title: Text(
        title,
        style: TextStyle(
          color: textColor,
          fontSize: 16,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.3,
        ),
      ),
    );
  }
}
