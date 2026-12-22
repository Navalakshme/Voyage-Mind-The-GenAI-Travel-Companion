import 'package:flutter/material.dart';

class AppColors {
  // Vibrant Theme Colors
  static const Color primary = Color(0xFFD562E8); // Pinkish purple
  static const Color primaryDark = Color(0xFF9E5DF5); // Bluish purple
  static const Color primaryLight = Color(0xFFF5E6FE);
  static const Color accent = Color(0xFF4982F2); // Vibrant blue
  static const Color accentLight = Color(0xFFE6F0FE);
  
  static const Color success = Color(0xFF56EA8C);
  static const Color successLight = Color(0xFFE6FBEA);
  static const Color warning = Color(0xFFFA9A3E);
  static const Color error = Color(0xFFEE5F72);

  static const Color bgLight = Color(0xFFF4F6FC); // Slightly tinted background
  static const Color bgCard = Color(0xFFFFFFFF);
  static const Color textPrimary = Color(0xFF1C1C1E);
  static const Color textSecondary = Color(0xFF6E6E73);
  static const Color textHint = Color(0xFFAEAEB2);
  static const Color divider = Color(0xFFE5E5EA);
  static const Color shadow = Color(0x1A000000);

  // Vibrant Card Colors for Lists/Categories
  static const Color cardBlue = Color(0xFF60B7EB);
  static const Color cardRed = Color(0xFFEE5F72);
  static const Color cardPurple = Color(0xFFAA61FA);
  static const Color cardOrange = Color(0xFFFA9A3E);
  static const Color cardTeal = Color(0xFF3EDFB3);

  // Bucket filter colors
  static const Color filterGreen = Color(0xFF83F1A2);
  static const Color filterBlue = Color(0xFF4AB5FA);
  static const Color filterOrange = Color(0xFFFBB375);

  // Category colors (kept for backwards compatibility but updated)
  static const Color restaurant = cardOrange;
  static const Color hotel = cardPurple;
  static const Color attraction = cardBlue;
  static const Color transport = cardTeal;
  static const Color fuel = cardRed;
}
