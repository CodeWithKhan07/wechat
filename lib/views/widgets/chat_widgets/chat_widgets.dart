import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

/// Widget for displaying chat message subtitle in chat list.
/// Shows last message with font weight based on read status.
class ChatSubtitle extends StatelessWidget {
  final String message;
  final bool isUnread;

  const ChatSubtitle({
    super.key,
    required this.message,
    required this.isUnread,
  });

  @override
  Widget build(BuildContext context) {
    return Text(
      message,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        color: isUnread ? const Color(0xFF1B202D) : const Color(0xFF757575),
        fontWeight: isUnread ? FontWeight.w600 : FontWeight.normal,
        fontSize: 13,
      ),
    );
  }
}

/// Shimmer loading animation for message bubbles.
/// Creates a pulsing placeholder while messages are loading.
class ShimmerBubble extends StatelessWidget {
  final bool isMe;

  const ShimmerBubble({super.key, required this.isMe});

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: Colors.grey[300]!,
      highlightColor: Colors.grey[100]!,
      child: Align(
        alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 15),
          width: MediaQuery.of(context).size.width * 0.5,
          height: 50,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(15),
          ),
        ),
      ),
    );
  }
}
