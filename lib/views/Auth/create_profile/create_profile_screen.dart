import 'dart:io'; // Required for File

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:wechat/controller/Profile/profile_controller.dart';
import 'package:wechat/views/widgets/header_text.dart';
import 'package:wechat/views/widgets/input_field/input_field.dart';
import 'package:wechat/views/widgets/main_header.dart';
import 'package:wechat/views/widgets/primary_button/primary_button.dart';

class CreateProfileScreen extends StatelessWidget {
  const CreateProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<ProfileController>();
    final formKey = GlobalKey<FormState>();
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      body: SafeArea(
        child: CustomScrollView(
          physics: const ClampingScrollPhysics(),
          slivers: [
            SliverFillRemaining(
              hasScrollBody: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: Column(
                  children: [
                    const SizedBox(height: 10),

                    // Top Navigation Bar
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // REMOVED Obx from here unless you are changing the icon based on a variable
                        IconButton(
                          onPressed: () {
                            if (!controller.loading.value) {
                              Get.back();
                            }
                          },
                          icon: const Icon(
                            Icons.arrow_back_ios_new_rounded,
                            size: 20,
                          ),
                        ),
                        Text(
                          "Step 2 of 2",
                          style: GoogleFonts.poppins(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF7D848D),
                          ),
                        ),
                        const SizedBox(width: 40),
                      ],
                    ),

                    const SizedBox(height: 30),
                    const MainHeader(
                      headline: "Complete Profile",
                      bodyText: "Almost there! Just set up your profile.",
                    ),
                    const SizedBox(height: 40),
                    Center(
                      child: Stack(
                        children: [
                          Obx(
                            () => Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: const Color(0xFFE0E0E0),
                                  width: 1,
                                ),
                              ),
                              child: CircleAvatar(
                                radius: 60,
                                backgroundColor: const Color(0xFFF1F2F6),
                                backgroundImage:
                                    controller.imagePath.value.isNotEmpty
                                    ? FileImage(
                                        File(controller.imagePath.value),
                                      )
                                    : null,
                                child: controller.imagePath.value.isEmpty
                                    ? const Icon(
                                        Icons.add_a_photo_outlined,
                                        size: 40,
                                        color: Color(0xFFBDBDBD),
                                      )
                                    : null,
                              ),
                            ),
                          ),
                          Positioned(
                            bottom: 0,
                            right: 0,
                            child: GestureDetector(
                              onTap: () => controller.pickImage(),
                              child: Container(
                                padding: const EdgeInsets.all(8),
                                decoration: const BoxDecoration(
                                  color: Color(0xFF33C9F2),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.edit,
                                  color: Colors.white,
                                  size: 18,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      "Upload your avatar",
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        color: const Color(0xFF7D848D),
                      ),
                    ),

                    const SizedBox(height: 40),
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.03),
                            blurRadius: 20,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: Form(
                        key: formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const HeaderText(header: "FULL NAME"),
                            const SizedBox(height: 10),
                            Obx(() {
                              return InputField(
                                enabled: !controller.loading.value,
                                inputAction: TextInputAction.next,
                                controller: controller.nameController,
                                hintText: "Type your full name",
                                prefixIcon: const Icon(
                                  Icons.person_outline_rounded,
                                  color: Color(0xFF33C9F2),
                                ),
                              );
                            }),
                            const SizedBox(height: 24),
                            const HeaderText(header: "USERNAME"),
                            const SizedBox(height: 10),
                            Obx(() {
                              return InputField(
                                enabled: !controller.loading.value,
                                inputAction: TextInputAction.done,
                                controller: controller.usernameController,
                                hintText: "Choose a username",
                                prefixIcon: const Icon(
                                  Icons.alternate_email_rounded,
                                  color: Color(0xFF33C9F2),
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),
                    Obx(
                      () => PrimaryButton(
                        label: "Complete Signup",
                        loading: controller
                            .loading
                            .value, // Pass the observable here
                        onTap: () => {
                          if (formKey.currentState!.validate())
                            if (!controller.loading.value)
                              {controller.completeProfile()},
                        },
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
