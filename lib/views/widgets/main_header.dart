import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class MainHeader extends StatelessWidget {
  final String headline;
  final String bodyText;
  const MainHeader({super.key, required this.headline, required this.bodyText});

  @override
  Widget build(BuildContext context) {
    return // 2. Welcome Titles
    Center(
      child: Column(
        children: [
          Text(
            headline,
            style: GoogleFonts.poppins(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF1A212E),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            bodyText,
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              fontSize: 14,
              color: const Color(0xFF7D848D),
            ),
          ),
        ],
      ),
    );
  }
}
