import 'package:flutter/material.dart';

/// Brand palette + per-service accent colours used across the app.
class AppColors {
  AppColors._();

  static const Color navy = Color(0xFF14213D);
  static const Color teal = Color(0xFF0AA89E);
  static const Color tealDeep = Color(0xFF067F8A);
  static const Color mint = Color(0xFF4FE0B6);
  static const Color violet = Color(0xFF7B5CFF);
  static const Color pink = Color(0xFFFF5D8F);
  static const Color orange = Color(0xFFFF9A3C);
  static const Color sun = Color(0xFFFFC53D);
  static const Color sky = Color(0xFF3DA9FC);

  static const LinearGradient brand = LinearGradient(
    colors: [Color(0xFF14213D), Color(0xFF067F8A), Color(0xFF0AA89E)],
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
  );

  static const LinearGradient sunrise = LinearGradient(
    colors: [Color(0xFFFF9A3C), Color(0xFFFF5D8F)],
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
  );

  static const LinearGradient aurora = LinearGradient(
    colors: [Color(0xFF7B5CFF), Color(0xFF3DA9FC)],
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
  );

  static const LinearGradient fresh = LinearGradient(
    colors: [Color(0xFF0AA89E), Color(0xFF4FE0B6)],
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
  );

  /// Two-colour gradient per service id (falls back to the brand colours).
  static List<Color> serviceColors(String serviceId) {
    switch (serviceId) {
      case 'ac_tech':
        return const [Color(0xFF3DA9FC), Color(0xFF4FE0F0)];
      case 'carpenter':
        return const [Color(0xFFFF9A3C), Color(0xFFFFC53D)];
      case 'blacksmith':
        return const [Color(0xFF6C7A96), Color(0xFF9AA8C4)];
      case 'electrician':
        return const [Color(0xFFFFB400), Color(0xFFFF7A00)];
      case 'mechanic':
        return const [Color(0xFFFF5D5D), Color(0xFFFF8F6B)];
      case 'plumber':
        return const [Color(0xFF2F80ED), Color(0xFF56CCF2)];
      case 'developer':
        return const [Color(0xFF7B5CFF), Color(0xFFB36BFF)];
      case 'tutor':
        return const [Color(0xFF0AA89E), Color(0xFF4FE0B6)];
      default:
        return const [Color(0xFF067F8A), Color(0xFF0AA89E)];
    }
  }

  static LinearGradient serviceGradient(String serviceId) {
    final c = serviceColors(serviceId);
    return LinearGradient(
      colors: c,
      begin: Alignment.topRight,
      end: Alignment.bottomLeft,
    );
  }

  /// Google Maps marker hue per service id.
  static double markerHue(String serviceId) {
    switch (serviceId) {
      case 'ac_tech':
        return 195;
      case 'carpenter':
        return 35;
      case 'blacksmith':
        return 225;
      case 'electrician':
        return 50;
      case 'mechanic':
        return 5;
      case 'plumber':
        return 215;
      case 'developer':
        return 270;
      case 'tutor':
        return 160;
      default:
        return 175;
    }
  }
}
