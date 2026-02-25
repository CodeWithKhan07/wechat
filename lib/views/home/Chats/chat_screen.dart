import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:emoji_picker_flutter/emoji_picker_flutter.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:wechat/routes/app_routes.dart';

import '../../../controller/chat/active_chat_controller.dart';
import '../../../data/models/message_ui_extension.dart';
import '../../../data/models/messege_model.dart';
import '../../../data/models/messege_status.dart';
import '../../../utils/app_utils.dart';
import '../../widgets/chat_widgets/chat_widgets.dart';
import 'media_preview_screen.dart';

class ChatScreen extends GetView<ActiveChatController> {
  const ChatScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvoked: (didPop) async {
        if (didPop) return;
        // final shouldPop = await controller.onBackPress();
        // if (shouldPop) Get.back();
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: const ChatAppBar(),
        body: const Column(
          children: [MessageListArea(), ChatInputBar(), EmojiSection()],
        ),
      ),
    );
  }
}

class MessageListArea extends GetView<ActiveChatController> {
  const MessageListArea({super.key});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Obx(() {
        if (controller.messages.isEmpty && !controller.isLoadingMore.value) {
          return Center(
            child: Text("Say hi! 👋", style: Theme.of(context).textTheme.bodyMedium!.copyWith(color: Colors.grey)),
          );
        }

        return NotificationListener<ScrollNotification>(
          onNotification: (ScrollNotification scrollInfo) {
            if (scrollInfo.metrics.pixels >=
                scrollInfo.metrics.maxScrollExtent - 200) {
              controller.loadMoreMessages();
            }
            return true;
          },
          child: ListView.builder(
            controller: controller.scrollController,
            reverse: true,
            cacheExtent: 300,
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 20),
            itemCount:
                controller.messages.length + (controller.hasMore ? 1 : 0),
            itemBuilder: (context, index) {
              if (index >= controller.messages.length) {
                return ShimmerBubble(isMe: index % 2 == 0);
              }

              final msg = controller.messages[index];

              return RepaintBoundary(
                key: ValueKey(msg.id),
                child: CustomChatBubble(
                  message: msg,
                  isMe: msg.senderId == controller.currentUserId,
                ),
              );
            },
          ),
        );
      }),
    );
  }
}

class ChatAppBar extends GetView<ActiveChatController>
    implements PreferredSizeWidget {
  const ChatAppBar({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final receiverData =
          controller.liveReceiverData.value ?? controller.getReceiverData();
      final bool isOnline = controller.receiverIsOnline.value;
      return AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        titleSpacing: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.black, size: 20),
          onPressed: () => Get.back(),
        ),
        title: InkWell(
          onTap: () {
            Get.toNamed(
              RouteNames.viewProfile,
              arguments: {'user': receiverData, 'isChatPage': true},
            );
          },
          child: Row(
            children: [
              Stack(
                children: [
                  Hero(
                    tag: 'avatar_${receiverData.id}',
                    child: CircleAvatar(
                      radius: 18,
                      backgroundColor: const Color(0xFFF3F6F9),
                      backgroundImage: receiverData.profilePicUrl.isNotEmpty
                          ? CachedNetworkImageProvider(
                              receiverData.profilePicUrl,
                            )
                          : null,
                      child: receiverData.profilePicUrl.isEmpty
                          ? const Icon(
                              Icons.person,
                              size: 18,
                              color: Colors.grey,
                            )
                          : null,
                    ),
                  ),
                  // Online Green Dot
                  if (isOnline)
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: Container(
                        height: 12,
                        width: 12,
                        decoration: BoxDecoration(
                          color: Colors.green,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      receiverData.name,
                      style: Theme.of(context).textTheme.titleSmall!.copyWith(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                    ),
                    Text(
                      controller.receiverIsTyping.value
                          ? "typing..."
                          : isOnline
                              ? "Online"
                              : controller.receiverLastSeen.value.isNotEmpty
                                  ? "Last seen ${controller.receiverLastSeen.value}"
                                  : "Offline",
                      style: Theme.of(context).textTheme.labelSmall!.copyWith(
                        fontSize: 11,
                        color: controller.receiverIsTyping.value || isOnline
                            ? Colors.green
                            : Colors.grey,
                        fontWeight: controller.receiverIsTyping.value || isOnline
                            ? FontWeight.w600
                            : FontWeight.normal,
                        fontStyle: controller.receiverIsTyping.value
                            ? FontStyle.italic
                            : FontStyle.normal,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    });
  }

  String _getLastSeenText(DateTime? lastOnline) {
    if (lastOnline == null) return "Offline";
    return "Last seen ${AppUtils.formatChatTimestamp(lastOnline)}";
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}

class ChatInputBar extends GetView<ActiveChatController> {
  const ChatInputBar({super.key});

  @override
  Widget build(BuildContext context) {
    return TapRegion(
      onTapOutside: (event) {
        FocusScope.of(context).unfocus();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: Colors.grey.shade100)),
        ),
        child: SafeArea(
          child: Row(
            children: [
              Obx(
                () => IconButton(
                  icon: Icon(
                    controller.showEmoji.value
                        ? Icons.keyboard
                        : Icons.emoji_emotions_outlined,
                    color: const Color(0xFF757575),
                  ),
                  onPressed: controller.toggleEmoji,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.attach_file, color: Color(0xFF757575)),
                onPressed: () => controller.openMediaPicker(context),
              ),
              const ChatTextField(),
              const SizedBox(width: 8),
              const SendButton(),
            ],
          ),
        ),
      ),
    );
  }
}

class ChatTextField extends GetView<ActiveChatController> {
  const ChatTextField({super.key});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFFF3F6F9),
          borderRadius: BorderRadius.circular(22),
        ),
        child: TextField(
          onTapOutside: (event) {},
          controller: controller.textController,
          focusNode: controller.focusNode,
          maxLines: 5,
          minLines: 1,
          style: Theme.of(context).textTheme.bodyLarge!.copyWith(fontSize: 15),
          decoration: InputDecoration(
            hintText: "Type a message...",
            hintStyle: Theme.of(context).textTheme.bodyMedium!.copyWith(color: Colors.grey),
            border: InputBorder.none,
            contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          ),
        ),
      ),
    );
  }
}

class SendButton extends GetView<ActiveChatController> {
  const SendButton({super.key});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: controller.sendMessage,
      child: const CircleAvatar(
        radius: 20,
        backgroundColor: Color(0xFF377DFF),
        child: Icon(Icons.send, color: Colors.white, size: 18),
      ),
    );
  }
}

class EmojiSection extends GetView<ActiveChatController> {
  const EmojiSection({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => Offstage(
        offstage: !controller.showEmoji.value,
        child: SizedBox(
          height: 250,
          child: EmojiPicker(
            textEditingController: controller.textController,
            config: const Config(),
          ),
        ),
      ),
    );
  }
}

class CustomChatBubble extends GetWidget<ActiveChatController> {
  final MessageModel message;
  final bool isMe;

  const CustomChatBubble({
    super.key,
    required this.message,
    required this.isMe,
  });

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final messageIdx = controller.messages.indexWhere(
        (m) => m.id == message.id,
      );
      if (messageIdx == -1) {
        return const SizedBox.shrink();
      }
      final currentMessage = controller.messages[messageIdx];

      return Align(
        alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
        child: Column(
          crossAxisAlignment: isMe
              ? CrossAxisAlignment.end
              : CrossAxisAlignment.start,
          children: [
            GestureDetector(
              onLongPress: () {
                Get.bottomSheet(
                  MessageContextMenu(
                    message: currentMessage,
                    currentUserId: controller.currentUserId,
                    onDeleteForMe: () =>
                        controller.deleteMessageForMe(currentMessage),
                    onDeleteForEveryone: () =>
                        controller.deleteMessageForEveryone(currentMessage),
                  ),
                  backgroundColor: Colors.white,
                  shape: const RoundedRectangleBorder(
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(25),
                    ),
                  ),
                  isScrollControlled: true,
                );
              },
              onTap:
                  (currentMessage.type != 'text' &&
                      (currentMessage.mediaUrl?.isNotEmpty ?? false))
                  ? () => Get.to(
                      () => GenericMediaPreview(
                        source: currentMessage.mediaUrl!,
                        type: currentMessage.type,
                      ),
                    )
                  : null,
              child: Container(
                margin: const EdgeInsets.symmetric(vertical: 4),
                padding: currentMessage.type == 'text'
                    ? const EdgeInsets.symmetric(horizontal: 14, vertical: 10)
                    : EdgeInsets.zero,
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.of(context).size.width * 0.75,
                ),
                decoration: BoxDecoration(
                  color: isMe
                      ? const Color(0xFF377DFF)
                      : const Color(0xFFF3F6F9),
                  borderRadius: BorderRadius.only(
                    topLeft: const Radius.circular(18),
                    topRight: const Radius.circular(18),
                    bottomLeft: Radius.circular(isMe ? 18 : 0),
                    bottomRight: Radius.circular(isMe ? 0 : 18),
                  ),
                ),
                child: MessageBody(message: currentMessage, isMe: isMe),
              ),
            ),
            BubbleStatus(
              message: currentMessage,
              isMe: isMe,
              currentUserId: controller.currentUserId,
            ),
          ],
        ),
      );
    });
  }
}

class MessageBody extends StatelessWidget {
  final MessageModel message;
  final bool isMe;

  const MessageBody({super.key, required this.message, required this.isMe});

  @override
  Widget build(BuildContext context) {
    if (message.type == 'text') {
      return Text(
        message.text,
        style: Theme.of(context).textTheme.bodyLarge!.copyWith(
          fontSize: 15,
          color: isMe ? Colors.white : Colors.black87,
          decoration: message.text.contains('[This message was deleted]')
              ? TextDecoration.lineThrough
              : null,
        ),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: Stack(
        alignment: Alignment.center,
        children: [
          MediaPreviewWidget(message: message),
          if (message.type == 'video')
            const CircleAvatar(
              backgroundColor: Colors.black45,
              child: Icon(Icons.play_arrow, color: Colors.white),
            ),
          if (message.status == MessageStatus.sending ||
              message.status == MessageStatus.pending)
            const CircularProgressIndicator(color: Colors.white),
        ],
      ),
    );
  }
}

class MediaPreviewWidget extends StatelessWidget {
  final MessageModel message;

  const MediaPreviewWidget({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    if (message.thumbnailUrl != null && message.thumbnailUrl!.isNotEmpty) {
      if (message.thumbnailUrl!.startsWith('http')) {
        return CachedNetworkImage(
          imageUrl: message.thumbnailUrl!,
          width: 230,
          height: 230,
          fit: BoxFit.cover,
          placeholder: (context, url) =>
              Container(color: Colors.grey[300], width: 230, height: 230),
          errorWidget: (context, url, error) => Container(
            width: 230,
            height: 230,
            color: Colors.grey[300],
            child: const Icon(Icons.broken_image),
          ),
        );
      } else {
        return Image.file(
          File(message.thumbnailUrl!),
          width: 230,
          height: 230,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => Container(
            width: 230,
            height: 230,
            color: Colors.grey[300],
            child: Icon(Icons.broken_image, color: Colors.grey[400]),
          ),
        );
      }
    }
    if (message.type == 'image' &&
        message.mediaUrl != null &&
        message.mediaUrl!.isNotEmpty) {
      return CachedNetworkImage(
        imageUrl: message.mediaUrl!,
        width: 230,
        height: 230,
        fit: BoxFit.cover,
        placeholder: (context, url) => Container(
          width: 230,
          height: 230,
          color: Colors.grey[200],
          child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
        ),
        errorWidget: (context, url, error) => Container(
          width: 230,
          height: 230,
          color: Colors.grey[300],
          child: const Icon(Icons.broken_image),
        ),
      );
    }
    return Container(
      width: 230,
      height: 230,
      color: Colors.black87,
      child: const Center(
        child: Icon(Icons.videocam, color: Colors.white54, size: 40),
      ),
    );
  }
}

class BubbleStatus extends GetWidget<ActiveChatController> {
  final MessageModel message;
  final bool isMe;
  final String currentUserId;

  const BubbleStatus({
    super.key,
    required this.message,
    required this.isMe,
    required this.currentUserId,
  });

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final messageIdx = controller.messages.indexWhere(
        (m) => m.id == message.id,
      );

      if (messageIdx == -1) {
        return const SizedBox.shrink();
      }

      final currentMsg = controller.messages[messageIdx];
      final (icon, color) = currentMsg.getStatusIndicator(currentUserId);

      return Padding(
        padding: const EdgeInsets.only(bottom: 6, left: 4, right: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              DateFormat('HH:mm').format(currentMsg.timestamp),
              style: Theme.of(context).textTheme.labelSmall!.copyWith(color: Colors.black45),
            ),
            if (isMe) ...[
              const SizedBox(width: 4),
              Icon(icon, size: 14, color: color),
            ],
          ],
        ),
      );
    });
  }
}

void _showMessageDeleteOptions({
  required BuildContext context,
  required MessageModel message,
  required ActiveChatController controller,
}) {
  final bool canDeleteForEveryone =
      message.senderId == controller.currentUserId;

  showModalBottomSheet(
    context: context,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (context) => Container(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.delete_outline, color: Colors.orange),
            title: const Text('Delete for me'),
            subtitle: const Text('Only you will see this deleted'),
            onTap: () {
              Navigator.pop(context);
              controller.deleteMessageForMe(message);
            },
          ),
          const Divider(),
          if (canDeleteForEveryone)
            ListTile(
              leading: const Icon(Icons.delete_sweep, color: Colors.red),
              title: const Text('Delete for everyone'),
              subtitle: const Text('Deleted for all participants'),
              onTap: () {
                Navigator.pop(context);
                controller.deleteMessageForEveryone(message);
              },
            )
          else
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Only sender can delete for everyone',
                style: Theme.of(context).textTheme.bodySmall!.copyWith(color: Colors.grey.shade600),
                textAlign: TextAlign.center,
              ),
            ),
        ],
      ),
    ),
  );
}
