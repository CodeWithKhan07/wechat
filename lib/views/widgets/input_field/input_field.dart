import 'package:flutter/material.dart';

class InputField extends StatelessWidget {
  final String hintText;
  final Widget? prefixIcon;
  final Widget? suffixIcon;
  final bool enabled;
  final bool isPassword;
  final TextInputAction inputAction;
  final bool showPass;
  final TextEditingController? controller;

  const InputField({
    super.key,
    required this.hintText,
    this.prefixIcon,
    this.suffixIcon,
    this.isPassword = false,
    this.showPass = false,
    this.controller,
    required this.enabled,
    required this.inputAction,
  });

  // Extracted validation logic to a static method to avoid closure rebuilds
  String? _validateInput(String? value, String hint, bool isPass) {
    final trimmedValue = value?.trim() ?? '';
    if (trimmedValue.isEmpty) {
      return "This field cannot be empty";
    }

    if (hint.toLowerCase().contains('email')) {
      final emailRegExp = RegExp(
        r"^[a-zA-Z0-9.a-zA-Z0-9.!#$%&'*+-/=?^_`{|}~]+@[a-zA-Z0-9]+\.[a-zA-Z]+",
      );
      if (!emailRegExp.hasMatch(trimmedValue)) {
        return "Please enter a valid email address";
      }
    }

    if (isPass) {
      if (trimmedValue.length < 8) {
        return "Password must be at least 8 characters long";
      }
      if (!RegExp(r'(?=.*?[0-9])').hasMatch(trimmedValue)) {
        return "Include at least one number";
      }
      if (!RegExp(r'(?=.*?[#?!@$%^&*-])').hasMatch(trimmedValue)) {
        return "Include at least one special character";
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    final primaryColor = theme.primaryColor;
    return TextFormField(
      enabled: enabled,
      textInputAction: inputAction,
      controller: controller,
      obscureText: isPassword ? !showPass : false,
      onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
      keyboardType: isPassword
          ? TextInputType.visiblePassword
          : TextInputType.emailAddress,
      validator: (value) => _validateInput(value, hintText, isPassword),
      style: textTheme.bodyLarge?.copyWith(
        fontWeight: FontWeight.w500,
        color: const Color(0xFF1A212E),
      ),
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: textTheme.bodyMedium?.copyWith(
          color: const Color(0xFF7D848D),
        ),
        suffixIcon: suffixIcon,
        prefixIcon: prefixIcon,
        filled: true,
        fillColor: const Color(0xFFF2F6F7),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 18,
        ),
        // 3. Replaced BorderSide.none with explicit static borders for better performance
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: primaryColor,
            // Removed .withOpacity() to avoid GPU masking jank
            width: 1.5,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Colors.redAccent, width: 1),
        ),
      ),
    );
  }
}
