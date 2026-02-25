import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:wechat/controller/Auth/auth_controller.dart';

import '../../../controller/Profile/profile_controller.dart';
import '../../widgets/primary_button/primary_button.dart';

class ProfileViewScreen extends GetView<ProfileController> {
  const ProfileViewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final authController = Get.find<AuthController>();
    return Scaffold(
      appBar: AppBar(
        title: const Text("My Profile"),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.transparent,
        // backgroundColor: Colors.white,
        // foregroundColor: Colors.black,
      ),
      body: Obx(() {
        if (controller.loading.value && controller.currentUser.value == null) {
          return const Center(child: CircularProgressIndicator());
        }

        final user = controller.currentUser.value;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Card(
                elevation: 0.5,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 40,
                    horizontal: 24,
                  ),
                  child: Column(
                    children: [
                      GestureDetector(
                        onTap: controller.isEditing.value
                            ? () => controller.pickImage()
                            : null,
                        child: Stack(
                          alignment: Alignment.bottomRight,
                          children: [
                            Obx(() {
                              ImageProvider? imageProvider;
                              if (controller.imagePath.value.isNotEmpty) {
                                imageProvider = FileImage(
                                  File(controller.imagePath.value),
                                );
                              } else if (user?.profilePicUrl != null &&
                                  user!.profilePicUrl.isNotEmpty) {
                                imageProvider = NetworkImage(
                                  user.profilePicUrl,
                                );
                              }

                              return CircleAvatar(
                                radius: 70,
                                backgroundColor: const Color(0xFFE1E5E8),
                                backgroundImage: imageProvider,
                                child: imageProvider == null
                                    ? const Icon(
                                        Icons.person,
                                        size: 60,
                                        color: Colors.white,
                                      )
                                    : null,
                              );
                            }),
                            if (controller.isEditing.value)
                              const CircleAvatar(
                                radius: 18,
                                backgroundColor: Colors.blue,
                                child: Icon(
                                  Icons.camera_alt,
                                  color: Colors.white,
                                  size: 16,
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 30),
                      if (!controller.isEditing.value) ...[
                        Text(
                          user?.name ?? '',
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          "@${user?.username ?? ''}",
                          style: const TextStyle(
                            fontSize: 16,
                            color: Colors.cyan,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          user?.email ?? '',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ] else ...[
                        TextField(
                          controller: controller.nameController,
                          decoration: const InputDecoration(
                            labelText: "Display Name",
                          ),
                        ),
                        const SizedBox(height: 20),
                        TextField(
                          controller: controller.usernameController,
                          decoration: const InputDecoration(
                            labelText: "Username",
                          ),
                        ),
                      ],
                      const SizedBox(height: 40),
                      PrimaryButton(
                        loading: controller.loading.value,
                        label: controller.isEditing.value
                            ? "Save Changes"
                            : "Edit Profile",
                        onTap: () {
                          if (controller.isEditing.value) {
                            controller.updateProfile();
                          } else {
                            controller.isEditing.value = true;
                          }
                        },
                      ),
                      if (controller.isEditing.value)
                        TextButton(
                          onPressed: () {
                            controller.cancelEdit();
                          },
                          child: const Text(
                            "Cancel",
                            style: TextStyle(color: Colors.red),
                          ),
                        ),
                      SizedBox(height: 30),
                      if (!controller.isEditing.value)
                        PrimaryButton(
                          label: "Logout",
                          onTap: () {
                            authController.logout();
                          },
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      }),
    );
  }
}
