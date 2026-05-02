import 'package:flutter/material.dart';
import 'app_colors.dart';

class AppTextStyles {
  // Main headings (big titles on screens)
  static const heading = TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.bold,
    color: AppColors.textLight,
    letterSpacing: 0.5,
  );

  // Smaller headings / section titles
  static const subheading = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w500,
    color: Colors.white70,
    letterSpacing: 0.2,
  );

  // Card titles (inside panels / forms)
  static const cardTitle = TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.bold,
    color: AppColors.primary,
    letterSpacing: 0.3,
  );

  // Card subtitles / descriptions
  static const cardSubtitle = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    color: Colors.black54,
    letterSpacing: 0.1,
  );

  // Button text
  static const button = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    color: Colors.white,
    letterSpacing: 0.5,
  );

  // General body text (for forms, labels, info text)
  static const body = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w400,
    color: Colors.black87,
  );

  // Form helper / labels
  static const form = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w400,
    color: Colors.grey,
  );

  // Input field text
  static const input = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w500,
    color: Colors.black87,
    letterSpacing: 0.2,
  );

  // Validation / error messages
  static const error = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    color: Colors.redAccent,
  );

  // Small hint/caption text
  static const caption = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w400,
    color: Colors.grey,
  );
  static const pay = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w400,
    color: Colors.white,
  );
  static const smallText = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w400,
    color: Colors.grey,
  );

  // ✅ Newly added styles (commonly needed)
  static const heading1 = TextStyle(
    fontSize: 24,
    fontWeight: FontWeight.bold,
    color: AppColors.textLight,
    letterSpacing: 0.3,
  );

  static const heading2 = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    color: AppColors.primary,
  );

  static const heading3 = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w500,
    color: AppColors.textLight,
  );

  static const bodySmall = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w400,
    color: Colors.black87,
  );

  static const link = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    color: AppColors.primary,
    decoration: TextDecoration.underline,
  );
}
