import 'package:flutter/material.dart';

class AppColors {
  static const Color primary = Color(0xFF008451);
  static const Color secondary = Color(0xFFD4AF37); // Gold
  static const Color background = Color(0xFFF9F9F9);
  static const Color surface = Colors.white;
  static const Color textPrimary = Color(0xFF2D2D2D);
  static const Color textSecondary = Color(0xFF757575);
  static const Color error = Color(0xFFD32F2F);
  
  static const LinearGradient greenGradient = LinearGradient(
    colors: [Color(0xFF008451), Color(0xFF00A36C)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
