import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class HeaderText extends StatelessWidget {
  final String header;
  const HeaderText({super.key, required this.header});

  @override
  Widget build(BuildContext context) {
    return Text(
      header,
      style: GoogleFonts.poppins(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: const Color(0xFF7D848D),
        letterSpacing: 1.0,
      ),
    );
  }
}
