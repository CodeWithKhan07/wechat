import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:wechat/data/models/user_model.dart';

import '../../../routes/app_routes.dart';

class ViewProfile extends StatelessWidget {
  const ViewProfile({super.key});

  @override
  Widget build(BuildContext context) {
    final Map<String, dynamic> args = Get.arguments;
    final UserModel user = args['user'];
    final bool isChatPage = args['isChatPage'] ?? false;
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const CircleAvatar(
            backgroundColor: Colors.white24,
            child: Icon(
              Icons.arrow_back_ios_new,
              color: Colors.white,
              size: 18,
            ),
          ),
          onPressed: () => Get.back(),
        ),
      ),
      body: Stack(
        children: [
          Container(
            height: Get.height,
            width: Get.width,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF377DFF), Color(0xFF0048CC)],
              ),
            ),
          ),
          Center(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 24),
              padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(30),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min, // Fits the content
                children: [
                  Hero(
                    tag: 'avatar_${user.id}',
                    child: Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: const Color(0xFF377DFF),
                          width: 4,
                        ),
                      ),
                      child: CircleAvatar(
                        backgroundColor: const Color(0xFFF3F6F9),
                        backgroundImage: user.profilePicUrl.isNotEmpty
                            ? CachedNetworkImageProvider(user.profilePicUrl)
                            : null,
                        radius: 70,
                        child: user.profilePicUrl.isEmpty
                            ? Icon(
                                Icons.person,
                                color: Colors.grey,
                                size: 28 * 0.8,
                              )
                            : null,
                      ),
                    ),
                  ),
                  const SizedBox(height: 25),

                  Text(
                    user.name,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1B202D),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "@${user.username}",
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 18,
                      color: Color(0xFF8E99AF),
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 40),

                  if (!isChatPage)
                    SizedBox(
                      width: double.infinity,
                      height: 60,
                      child: ElevatedButton(
                        onPressed: () {
                          Get.toNamed(RouteNames.chatscreen, arguments: user);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF377DFF),
                          foregroundColor: Colors.white,
                          elevation: 8,
                          shadowColor: const Color(0xFF377DFF).withOpacity(0.4),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.chat_bubble_rounded, size: 20),
                            SizedBox(width: 12),
                            Text(
                              "Start Conversation",
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
