import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:wechat/controller/Auth/auth_controller.dart';
import 'package:wechat/routes/app_routes.dart';
import 'package:wechat/views/widgets/action_text/action_text.dart';
import 'package:wechat/views/widgets/divider_widget.dart';
import 'package:wechat/views/widgets/main_header.dart';

import '../../widgets/header_text.dart';
import '../../widgets/input_field/input_field.dart';
import '../../widgets/primary_button/primary_button.dart';
import '../../widgets/social_button/social_button.dart';

class SignupScreen extends StatelessWidget {
  const SignupScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<AuthController>();
    final formKey = GlobalKey<FormState>();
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
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                          onPressed: () {
                            if (!controller.loading.value) Get.back();
                          },
                          icon: const Icon(
                            Icons.arrow_back_ios_new_rounded,
                            size: 20,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF33C9F2).withOpacity(0.1),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            "STEP 1 OF 2",
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF33C9F2),
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 30),
                    const MainHeader(
                      headline: "Create Account",
                      bodyText:
                          "Enter your email and create a password to get started.",
                    ),
                    const SizedBox(height: 30),

                    Form(
                      key: formKey,
                      child: Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF9F9F9),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: const Color(0xFFF1F1F1)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const HeaderText(header: "Email"),
                            const SizedBox(height: 10),
                            Obx(() {
                              return InputField(
                                enabled: !controller.loading.value,
                                inputAction: TextInputAction.next,
                                controller: controller.emailController,
                                hintText: "name@example.com",
                                suffixIcon: const Icon(
                                  Icons.mail_outline_rounded,
                                  color: Color(0xFF7D848D),
                                ),
                              );
                            }),
                            const SizedBox(height: 24),
                            const HeaderText(header: "Password"),
                            const SizedBox(height: 10),
                            Obx(
                              () => InputField(
                                enabled: !controller.loading.value,
                                inputAction: TextInputAction.done,
                                controller: controller.passwordController,
                                hintText: "••••••••",
                                isPassword: true,
                                showPass: controller.showPassword.value,
                                suffixIcon: IconButton(
                                  onPressed:
                                      controller.togglePasswordVisibility,
                                  icon: Icon(
                                    controller.showPassword.value
                                        ? Icons.visibility_off_outlined
                                        : Icons.visibility_outlined,
                                    color: const Color(0xFF7D848D),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 32),

                    Obx(
                      () => PrimaryButton(
                        label: "Next",
                        loading: controller.loading.value,
                        onTap: () {
                          if (formKey.currentState!.validate()) {
                            controller.signUpWithEmail();
                          }
                        },
                      ),
                    ),

                    const SizedBox(height: 32),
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
                    const SizedBox(height: 35),
                    AuthActionText(
                      question: "Already have an account?",
                      actionLabel: "Log In",
                      onTap: () {
                        if (!controller.loading.value) {
                          Get.offAllNamed(RouteNames.login);
                        }
                      },
                    ),
                    const SizedBox(height: 15),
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
