import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:wechat/controller/Auth/auth_controller.dart';
import 'package:wechat/routes/app_routes.dart';
import 'package:wechat/views/widgets/action_text/action_text.dart';
import 'package:wechat/views/widgets/divider_widget.dart';
import 'package:wechat/views/widgets/header_text.dart';
import 'package:wechat/views/widgets/main_header.dart';
import 'package:wechat/views/widgets/primary_button/primary_button.dart';
import 'package:wechat/views/widgets/social_button/social_button.dart';

import '../../widgets/input_field/input_field.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final formKey = GlobalKey<FormState>();
    final controller = Get.find<AuthController>();
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: CustomScrollView(
          physics: const ClampingScrollPhysics(),
          slivers: [
            SliverFillRemaining(
              hasScrollBody: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 20),
                    Center(
                      child: Container(
                        width: 120,
                        height: 120,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(28),
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xFF33C9F2), Color(0xFF1B95BB)],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF33C9F2).withOpacity(0.3),
                              blurRadius: 20,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        child: const Center(
                          child: Icon(
                            Icons.chat_bubble_rounded,
                            size: 60,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 30),

                    const MainHeader(
                      headline: "Welcome Back",
                      bodyText: "Sign in to continue",
                    ),

                    const SizedBox(height: 30),
                    Form(
                      key: formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const HeaderText(header: "Email Address"),
                          const SizedBox(height: 10),
                          Obx(() {
                            return InputField(
                              enabled: !controller.loading.value,
                              inputAction: TextInputAction.next,
                              controller: controller.emailController,
                              hintText: "Enter your email",
                              prefixIcon: Icon(
                                Icons.mail_outline_rounded,
                                color: Color(0xFF33C9F2),
                                size: 22,
                              ),
                            );
                          }),
                          const SizedBox(height: 20),
                          const HeaderText(header: "Password"),
                          const SizedBox(height: 10),
                          Obx(
                            () => InputField(
                              enabled: !controller.loading.value,
                              inputAction: TextInputAction.done,
                              controller: controller.passwordController,
                              hintText: "Enter your password",
                              showPass: controller.showPassword.value,
                              isPassword: true,
                              prefixIcon: Icon(
                                Icons.lock_outline_rounded,
                                color: Color(0xFF33C9F2),
                                size: 22,
                              ),
                              suffixIcon: IconButton(
                                onPressed: () {
                                  controller.togglePasswordVisibility();
                                },
                                icon: Icon(
                                  controller.showPassword.value
                                      ? Icons.visibility_off_outlined
                                      : Icons.visibility_outlined,
                                ),
                              ),
                            ),
                          ),

                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: () {
                                if (!controller.loading.value) {
                                  Get.toNamed(RouteNames.forgotPassword);
                                }
                              },
                              child: Text(
                                "Forgot Password?",
                                style: GoogleFonts.poppins(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: const Color(0xFF33C9F2),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 24),
                          Obx(
                            () => PrimaryButton(
                              label: "Login",
                              onTap: () {
                                if (formKey.currentState!.validate()) {
                                  controller.loginWithEmail();
                                }
                              },
                              loading: controller.loading.value,
                            ),
                          ),
                          const SizedBox(height: 24),
                          const DividerWidget(),
                          const SizedBox(height: 24),
                          Center(
                            child: SocialButton(
                              logopath: "assets/google.png",
                              onTap: () {
                                if (!controller.loading.value) {
                                  controller.loginWithGoogle();
                                }
                              },
                            ),
                          ),
                          const SizedBox(height: 20),
                          AuthActionText(
                            question: "Don't Have an Account ?",
                            actionLabel: "Sign Up",
                            onTap: () {
                              if (!controller.loading.value) {
                                Get.toNamed(RouteNames.signUp);
                              }
                            },
                          ),
                          const SizedBox(height: 15),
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
