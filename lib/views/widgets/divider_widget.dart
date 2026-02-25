import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class DividerWidget extends StatelessWidget {
  const DividerWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return // 7. Divider
    Row(
      children: [
        const Expanded(child: Divider(thickness: 1, color: Color(0xFFF1F1F1))),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            "Or continue with",
            style: GoogleFonts.poppins(
              fontSize: 13,
              color: const Color(0xFF7D848D),
            ),
          ),
        ),
        const Expanded(child: Divider(thickness: 1, color: Color(0xFFF1F1F1))),
      ],
    );
  }
}
