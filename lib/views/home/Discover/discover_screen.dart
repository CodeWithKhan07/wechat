import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:wechat/routes/app_routes.dart';

import '../../../controller/search/user_search_controller.dart';
import '../../../data/models/user_model.dart';

class DiscoverScreen extends GetView<UserSearchController> {
  const DiscoverScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: const DiscoverAppBar(),
      body: Column(
        children: [
          const DiscoverSearchField(),
          Expanded(
            child: Obx(() {
              // Show loading only on initial fetch or when performing a fresh search
              if (controller.isLoading.value &&
                  controller.searchResults.isEmpty &&
                  controller.suggestedUsers.isEmpty) {
                return const Center(child: CupertinoActivityIndicator());
              }

              return ListView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                cacheExtent: 200,
                children: [
                  // --- RECENT SEARCHES SECTION ---
                  if (controller.query.isEmpty &&
                      controller.recentSearches.isNotEmpty) ...[
                    SectionHeader(
                      title: "RECENT SEARCHES",
                      actionLabel: "Clear",
                      onActionTap: () => controller.clearRecent(),
                    ),
                    const SizedBox(height: 15),
                    const RecentSearchesList(),
                    const SizedBox(height: 30),
                  ],

                  // --- MAIN LIST HEADER ---
                  SectionHeader(
                    title: controller.query.isNotEmpty
                        ? "SEARCH RESULTS"
                        : "SUGGESTED PEOPLE",
                  ),
                  const SizedBox(height: 15),

                  // --- DYNAMIC LIST (SEARCH OR SUGGESTED) ---
                  const SearchResultsList(),

                  // Bottom padding for a cleaner look
                  const SizedBox(height: 30),
                ],
              );
            }),
          ),
        ],
      ),
    );
  }
}

// --- APP BAR ---
class DiscoverAppBar extends StatelessWidget implements PreferredSizeWidget {
  const DiscoverAppBar({super.key});

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: Colors.white,
      elevation: 0,
      centerTitle: true,
      title: const Text(
        "Find Friends",
        style: TextStyle(
          color: Color(0xFF1B202D),
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}

class DiscoverSearchField extends GetView<UserSearchController> {
  const DiscoverSearchField({super.key});

  @override
  Widget build(BuildContext context) {
    return TapRegion(
      onTapOutside: (_) => FocusScope.of(context).unfocus(),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: Container(
          decoration: BoxDecoration(
            color: const Color(0xFFF3F6F9),
            borderRadius: BorderRadius.circular(15),
          ),
          child: CupertinoSearchTextField(
            onChanged: (val) => controller.searchUsers(val),
            backgroundColor: Colors.transparent,
            placeholder: "Search by name or username",
            prefixIcon: const Padding(
              padding: EdgeInsets.only(left: 8),
              child: Icon(
                CupertinoIcons.search,
                color: Color(0xFF377DFF),
                size: 20,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class RecentSearchesList extends GetView<UserSearchController> {
  const RecentSearchesList({super.key});

  @override
  Widget build(BuildContext context) {
    // Obx here ensures chips update when user stream data changes (name/avatar)
    return Obx(() {
      return SizedBox(
        height: 45,
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          itemCount: controller.recentSearches.length,
          itemBuilder: (context, index) =>
              RecentSearchChip(user: controller.recentSearches[index]),
        ),
      );
    });
  }
}

class SearchResultsList extends GetView<UserSearchController> {
  const SearchResultsList({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final bool isSearching = controller.query.isNotEmpty;
      final List<UserModel> displayList = isSearching
          ? controller.searchResults
          : controller.suggestedUsers;

      if (isSearching && displayList.isEmpty && !controller.isLoading.value) {
        return const Center(
          child: Padding(
            padding: EdgeInsets.only(top: 40),
            child: Column(
              children: [
                Icon(CupertinoIcons.search, size: 40, color: Colors.grey),
                SizedBox(height: 10),
                Text("No users found", style: TextStyle(color: Colors.grey)),
              ],
            ),
          ),
        );
      }

      if (!isSearching && displayList.isEmpty && !controller.isLoading.value) {
        return const Center(
          child: Padding(
            padding: EdgeInsets.only(top: 40),
            child: Text(
              "No suggestions yet",
              style: TextStyle(color: Colors.grey),
            ),
          ),
        );
      }

      return ListView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: displayList.length,
        // CRITICAL: Using ValueKey with ID to handle real-time stream updates correctly
        itemBuilder: (context, index) {
          final user = displayList[index];
          return SuggestedPersonCard(
            key: ValueKey(user.id),
            user: user,
            onTap: () {
              controller.addToRecent(user);
              Get.toNamed(
                RouteNames.viewProfile,
                arguments: {'user': user, 'isChatPage': false},
              );
            },
          );
        },
      );
    });
  }
}

class CommonAvatar extends StatelessWidget {
  final String imageUrl;
  final double radius;

  const CommonAvatar({super.key, required this.imageUrl, this.radius = 28});

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: radius,
      backgroundColor: const Color(0xFFF3F6F9),
      backgroundImage: imageUrl.isNotEmpty
          ? CachedNetworkImageProvider(imageUrl)
          : null,
      child: imageUrl.isEmpty
          ? Icon(Icons.person, color: Colors.grey, size: radius * 0.8)
          : null,
    );
  }
}

class SectionHeader extends StatelessWidget {
  final String title;
  final String? actionLabel;
  final VoidCallback? onActionTap;

  const SectionHeader({
    super.key,
    required this.title,
    this.actionLabel,
    this.onActionTap,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            color: Color(0xFF8E99AF),
            letterSpacing: 0.5,
          ),
        ),
        if (onActionTap != null)
          GestureDetector(
            onTap: onActionTap,
            child: Text(
              actionLabel ?? "",
              style: const TextStyle(
                fontSize: 13,
                color: Color(0xFF377DFF),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
      ],
    );
  }
}

class RecentSearchChip extends StatelessWidget {
  final UserModel user;

  const RecentSearchChip({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(right: 12),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F6F9),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          CommonAvatar(imageUrl: user.profilePicUrl, radius: 11),
          const SizedBox(width: 8),
          Text(
            user.name,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Color(0xFF1B202D),
            ),
          ),
        ],
      ),
    );
  }
}

class SuggestedPersonCard extends StatelessWidget {
  final UserModel user;
  final VoidCallback onTap;

  const SuggestedPersonCard({
    super.key,
    required this.user,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.02),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Hero(
              tag: 'avatar_${user.id}',
              child: CommonAvatar(imageUrl: user.profilePicUrl, radius: 26),
            ),
            const SizedBox(width: 15),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    user.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: Color(0xFF1B202D),
                    ),
                  ),
                  Text(
                    "@${user.username}",
                    style: const TextStyle(
                      color: Color(0xFF8E99AF),
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.arrow_forward_ios,
              size: 12,
              color: Color(0xFF8E99AF),
            ),
          ],
        ),
      ),
    );
  }
}
