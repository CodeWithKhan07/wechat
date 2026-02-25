import 'package:flutter/material.dart';

class SocialButton extends StatelessWidget {
  final String logopath;
  final VoidCallback onTap;

  const SocialButton({super.key, required this.logopath, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        // Defining equal height and width for a square/pill base
        height: 55,
        width: 80,
        decoration: BoxDecoration(
          border: Border.all(color: const Color(0xFFF1F1F1)),
          borderRadius: BorderRadius.circular(10), // Pill shape
        ),
        child: Center(
          child: Container(
            // Mid-sized rounded square for the logo
            height: 32,
            width: 32,
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(8)),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.asset(logopath, fit: BoxFit.contain),
            ),
          ),
        ),
      ),
    );
  }
}
