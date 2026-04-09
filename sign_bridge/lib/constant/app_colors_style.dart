import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

class T {
  // Display
  static TextStyle display = GoogleFonts.sora(
    fontSize: 38,
    fontWeight: FontWeight.w800,
    color: AppColors.white,
    letterSpacing: 7,
  );

  // Headings
  static TextStyle h1 = GoogleFonts.sora(
    fontSize: 26,
    fontWeight: FontWeight.w800,
    color: AppColors.white,
    letterSpacing: -0.3,
  );

  static TextStyle h2 = GoogleFonts.sora(
    fontSize: 20,
    fontWeight: FontWeight.w800,
    color: AppColors.textDark,
    letterSpacing: -0.3,
  );

  static TextStyle h3 = GoogleFonts.sora(
    fontSize: 15,
    fontWeight: FontWeight.w700,
    color: AppColors.textDark,
    letterSpacing: -0.2,
  );

  // Body
  static TextStyle body = GoogleFonts.sora(
    fontSize: 13,
    fontWeight: FontWeight.w400,
    color: AppColors.textMedium,
    height: 1.6,
  );

  static TextStyle bodyWhite = GoogleFonts.sora(
    fontSize: 13,
    fontWeight: FontWeight.w400,
    color: Colors.white70,
    height: 1.6,
  );

  // Button
  static TextStyle button = GoogleFonts.sora(
    fontSize: 14,
    fontWeight: FontWeight.w700,
    color: AppColors.white,
    letterSpacing: 0.2,
  );

  static TextStyle buttonBlue = GoogleFonts.sora(
    fontSize: 14,
    fontWeight: FontWeight.w700,
    color: AppColors.primaryDark,
    letterSpacing: 0.2,
  );

  // Labels & small
  static TextStyle label = GoogleFonts.sora(
    fontSize: 10,
    fontWeight: FontWeight.w700,
    color: AppColors.textLight,
    letterSpacing: 1.5,
  );

  static TextStyle caption = GoogleFonts.sora(
    fontSize: 11,
    fontWeight: FontWeight.w400,
    color: AppColors.textLight,
    height: 1.6,
  );

  static TextStyle eyebrow = GoogleFonts.sora(
    fontSize: 10,
    fontWeight: FontWeight.w600,
    color: Colors.white60,
    letterSpacing: 2,
  );

  static TextStyle subHero = GoogleFonts.sora(
    fontSize: 13,
    fontWeight: FontWeight.w400,
    color: Colors.white60,
    height: 1.5,
  );

  static TextStyle link = GoogleFonts.sora(
    fontSize: 12,
    fontWeight: FontWeight.w700,
    color: AppColors.primary,
  );
}