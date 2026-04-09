import 'package:flutter/material.dart';

class AppColors {
  // Brand
  static const Color primary      = Color(0xFF1A8FE3);
  static const Color primaryDark  = Color(0xFF0B5EAE);
  static const Color gradStart    = Color(0xFF2AABFF);
  static const Color gradEnd      = Color(0xFF0B5EAE);

  // Backgrounds
  static const Color bgPage       = Color(0xFFF5F9FF);
  static const Color bgCard       = Color(0xFFF7FBFF);
  static const Color bgInput      = Color(0xFFF7FBFF);
  static const Color white        = Color(0xFFFFFFFF);

  // Borders
  static const Color borderLight  = Color(0xFFEAF2FB);
  static const Color borderMid    = Color(0xFFD0E8FF);
  static const Color iconBg       = Color(0xFFD6ECFF);

  // Text
  static const Color textDark     = Color(0xFF1A2540);
  static const Color textMedium   = Color(0xFF4A6080);
  static const Color textLight    = Color(0xFF9AB0C4);

  // Gradients
  static const LinearGradient mainGrad = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [gradStart, gradEnd],
  );

  static const LinearGradient heroGrad = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF2AABFF), Color(0xFF0B5EAE)],
  );
}



