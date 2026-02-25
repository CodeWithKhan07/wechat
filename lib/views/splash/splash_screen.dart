import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:wechat/services/splash_service.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    SplashService.handleAppRouting();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -0.4),
            radius: 1.0,
            colors: [
              Color(0xFFE0F7FA), // Soft cyan at the top
              Color(0xFFF8FBFF), // Modern white background
            ],
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Spacer(flex: 3),

            // Modern Logo Container
            Container(
              width: 140,
              height: 140,
              decoration: BoxDecoration(
                color: Theme.of(context).primaryColor,
                borderRadius: BorderRadius.circular(35),
                boxShadow: [
                  BoxShadow(
                    color: Theme.of(context).primaryColor.withOpacity(0.3),
                    blurRadius: 30,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: const Icon(
                Icons.chat_bubble_rounded, // Web-style icon
                size: 70,
                color: Colors.white,
              ),
            ),

            const SizedBox(height: 24),

            // App Name using Poppins from Theme
            Text(
              'WeChat',
              style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                letterSpacing: -1,
                fontWeight: FontWeight.bold,
              ),
            ),

            const Spacer(flex: 2),

            Lottie.asset('assets/loading.json', height: 150, width: 200),

            const SizedBox(height: 40),

            // Footer Branding
            Text(
              'SECURE & STYLISH',
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                letterSpacing: 2.0,
                color: Theme.of(context).primaryColor,
              ),
            ),

            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }
}
