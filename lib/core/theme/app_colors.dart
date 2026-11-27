import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  static const primary = Color(0xFF065F46);
  static const secondary = Color(0xFF047857);
  static const accent = Color(0xFF10B981);
  static const dark = Color(0xFF0F172A);
  static const background = Color(0xFFF8FAFC);

  static const heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF065F46), Color(0xFF10B981), Color(0xFFA7F3D0)],
  );
}

// #065F46 → #10B981 → #A7F3D0