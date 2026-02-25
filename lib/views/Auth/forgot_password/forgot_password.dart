import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:wechat/controller/Auth/auth_controller.dart';
import 'package:wechat/views/widgets/header_text.dart';
import 'package:wechat/views/widgets/input_field/input_field.dart';
import 'package:wechat/views/widgets/main_header.dart';
import 'package:wechat/views/widgets/primary_button/primary_button.dart';

class ForgotPasswordScreen extends StatelessWidget {
  const ForgotPasswordScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final formKey = GlobalKey<FormState>();
    final controller = Get.find<AuthController>();
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      body: SafeArea(
        child: CustomScrollView(
          physics: const ClampingScrollPhysics(),
          slivers: [
            SliverFillRemaining(
              hasScrollBody: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20.0),
                child: Column(
                  children: [
                    const SizedBox(height: 10),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: IconButton(
                        onPressed: () => Get.back(),
                        icon: const Icon(
                          Icons.arrow_back_ios_new_rounded,
                          size: 20,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Header stays outside the card for a modern look
                    const MainHeader(
                      headline: "Reset Password",
                      bodyText: "Enter your email to receive a reset link",
                    ),

                    const SizedBox(height: 30),

                    // The Main Content Card
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.04),
                            blurRadius: 20,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const HeaderText(header: "Email Address"),
                          const SizedBox(height: 10),
                          Form(
                            key: formKey,
                            child: InputField(
                              enabled: true,
                              controller: controller.emailController,
                              inputAction: TextInputAction.done,
                              hintText: "Enter your email",
                              prefixIcon: Icon(
                                Icons.mail_outline_rounded,
                                color: Color(0xFF33C9F2),
                                size: 22,
                              ),
                            ),
                          ),
                          const SizedBox(height: 32),
                          Obx(() {
                            return PrimaryButton(
                              label: "Send Link",
                              onTap: () {
                                if (formKey.currentState!.validate()) {
                                  if (!controller.loading.value) {
                                    controller.forgotPassword(
                                      email: controller.emailController.text,
                                    );
                                  }
                                }
                              },
                              loading: controller.loading.value,
                            );
                          }),
                        ],
                      ),
                    ),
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
