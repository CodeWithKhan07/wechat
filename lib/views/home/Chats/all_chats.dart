import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:wechat/utils/app_utils.dart';

import '../../../controller/chat/all_chats_controller.dart';
import '../../../data/models/chat_model.dart';
import '../../../data/models/messege_status.dart';
import '../../../data/models/user_model.dart';
import '../../../routes/app_routes.dart';

class AllChatsScreen extends GetView<AllChatsController> {
  const AllChatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FB),
      appBar: AppBar(
        title: const Text(
          "Chats",
          style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        elevation: 0.5,
      ),
      body: Column(
        children: [
          const _ChatSearchBar(),
          Expanded(
            child: Obx(() {
              if (controller.isLoading.value && controller.chatList.isEmpty) {
                return const Center(child: CircularProgressIndicator());
              }
              final listToDisplay = controller.filteredChats;
              if (listToDisplay.isEmpty) {
                return const Center(child: Text("No conversations yet"));
              }

              return GetBuilder<AllChatsController>(
                id: 'chat_list',
                builder: (controller) {
                  return ListView.builder(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    cacheExtent: 200,
                    addRepaintBoundaries: true,
                    itemCount: listToDisplay.length,
                    itemBuilder: (context, index) =>
                        _ChatListItem(data: listToDisplay[index]),
                  );
                },
              );
            }),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Get.toNamed(RouteNames.discover),
        backgroundColor: const Color(0xFF377DFF),
        child: const Icon(CupertinoIcons.chat_bubble_fill, color: Colors.white),
      ),
    );
  }
}

class _ChatListItem extends GetView<AllChatsController> {
  final ChatModel data;

  const _ChatListItem({required this.data});

  void _showDeleteConfirmation(BuildContext context) {
    Get.dialog(
      Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: Colors.white,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Stylized Icon Header
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.red.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  CupertinoIcons.delete_solid,
                  color: Colors.redAccent,
                  size: 32,
                ),
              ),
              const SizedBox(height: 20),

              const Text(
                'Delete Chat?',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1B202D),
                ),
              ),
              const SizedBox(height: 12),

              const Text(
                'This will remove the conversation from your inbox. The other person will still be able to see it.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  color: Color(0xFF8E99AF),
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 24),

              // Action Buttons
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Get.back(),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        side: const BorderSide(color: Color(0xFFF3F6F9)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'Cancel',
                        style: TextStyle(
                          color: Color(0xFF1B202D),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        Get.back();
                        controller.deleteChat(data.id);
                        AppUtils.showToast(msg: 'Chat deleted');
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.redAccent,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'Delete',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      barrierDismissible: true,
      transitionCurve: Curves.easeInOutBack,
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Dismissible(
          key: Key(data.id),
          direction: DismissDirection.endToStart,
          background: Container(
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.only(right: 20),
            decoration: BoxDecoration(
              color: Colors.red.withOpacity(0.9),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(Icons.delete, color: Colors.white, size: 28),
          ),
          secondaryBackground: Container(
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.only(right: 20),
            decoration: BoxDecoration(
              color: Colors.red,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(
              Icons.delete_forever,
              color: Colors.white,
              size: 28,
            ),
          ),
          confirmDismiss: (direction) async {
            _showDeleteConfirmation(context);
            return false;
          },
          child: ChatCard(chat: data),
        ),
      ),
    );
  }
}

class ChatCard extends GetView<AllChatsController> {
  final ChatModel chat;

  const ChatCard({super.key, required this.chat});

  @override
  Widget build(BuildContext context) {
    final String otherUserId = chat.participants.firstWhere(
      (id) => id != controller.currentUserId,
      orElse: () => "",
    );

    final bool hasUnread =
        chat.lastSenderId != controller.currentUserId && chat.unreadCount > 0;
    final UserModel? user = controller.hiveRepo.getCachedUser(otherUserId);
    final bool isTyping =
        controller.typingStatuses[chat.id] == true;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8),
        ],
      ),
      child: ListTile(
        onTap: () {
          final argument = user ?? otherUserId;
          Get.toNamed(RouteNames.chatscreen, arguments: argument);
        },
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: Hero(
          tag: 'avatar_${user?.id}',
          child: CircleAvatar(
            radius: 26,
            backgroundColor: const Color(0xFFF3F6F9),
            backgroundImage:
                (user?.profilePicUrl != null && user!.profilePicUrl.isNotEmpty)
                ? CachedNetworkImageProvider(user.profilePicUrl)
                : null,
            child: (user?.profilePicUrl == null || user!.profilePicUrl.isEmpty)
                ? const Icon(Icons.person, color: Colors.grey)
                : null,
          ),
        ),
        title: Text(
          user?.name ?? "Loading...",
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
        ),
        subtitle: isTyping
            ? const Text(
                "typing...",
                style: TextStyle(
                  color: Colors.green,
                  fontWeight: FontWeight.w600,
                  fontStyle: FontStyle.italic,
                ),
              )
            : Text(
                chat.lastMessage,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: hasUnread ? Colors.black : Colors.grey,
                  fontWeight: hasUnread ? FontWeight.w600 : FontWeight.normal,
                ),
              ),
        trailing: SizedBox(
          width: 80,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                AppUtils.formatChatTimestamp(chat.lastTimestamp),
                style: TextStyle(
                  fontSize: 11,
                  color: hasUnread
                      ? const Color(0xFF377DFF)
                      : const Color(0xFFA1A1A1),
                ),
              ),
              const SizedBox(height: 6),
              if (hasUnread)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: const BoxDecoration(
                    color: Color(0xFF377DFF),
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    chat.unreadCount.toString(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                )
              else if (chat.lastSenderId == controller.currentUserId)
                Builder(
                  builder: (context) {
                    IconData iconData = Icons.done;
                    Color iconColor = Colors.grey;

                    switch (chat.lastMessageStatus) {
                      case MessageStatus.pending:
                      case MessageStatus.sending:
                        iconData = Icons.access_time;
                        break;
                      case MessageStatus.sent:
                        iconData = Icons.done;
                        break;
                      case MessageStatus.delivered:
                        iconData = Icons.done_all;
                        break;
                      case MessageStatus.read:
                        iconData = Icons.done_all;
                        iconColor = const Color(0xFF377DFF);
                        break;
                      case MessageStatus.failed:
                        iconData = Icons.error_outline;
                        iconColor = Colors.red;
                        break;
                      case null:
                        iconData = chat.isSeen ? Icons.done_all : Icons.done;
                        iconColor = chat.isSeen
                            ? const Color(0xFF377DFF)
                            : Colors.grey;
                        break;
                    }

                    return Icon(iconData, size: 16, color: iconColor);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChatSearchBar extends GetView<AllChatsController> {
  const _ChatSearchBar();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: CupertinoSearchTextField(
        onChanged: (value) => controller.searchQuery.value = value,
        placeholder: "Search chats...",
        borderRadius: BorderRadius.circular(12),
      ),
    );
  }
}
