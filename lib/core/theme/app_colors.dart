import 'package:flutter/material.dart';

// =============================================================================
// COLORS
// =============================================================================

/// Vibrant color palette inspired by Gabon - green and gold
class LightModeColors {
  // Primary: Rich emerald green (Gabon forest)
  static const lightPrimary = Color(0xFF00A86B);
  static const lightOnPrimary = Color(0xFFFFFFFF);
  static const lightPrimaryContainer = Color(0xFFB3F0D8);
  static const lightOnPrimaryContainer = Color(0xFF003823);

  // Secondary: Golden yellow (Gabon sun)
  static const lightSecondary = Color(0xFFFDB927);
  static const lightOnSecondary = Color(0xFF2A2A2A);

  // Tertiary: Ocean blue
  static const lightTertiary = Color(0xFF0EA5E9);
  static const lightOnTertiary = Color(0xFFFFFFFF);

  // Error colors
  static const lightError = Color(0xFFDC2626);
  static const lightOnError = Color(0xFFFFFFFF);
  static const lightErrorContainer = Color(0xFFFEE2E2);
  static const lightOnErrorContainer = Color(0xFF7F1D1D);

  // Surface and background
  static const lightSurface = Color(0xFFFFFFFF);
  static const lightOnSurface = Color(0xFF1A1A1A);
  static const lightBackground = Color(0xFFF8FAF9);
  static const lightSurfaceVariant = Color(0xFFF0F9F4);
  static const lightOnSurfaceVariant = Color(0xFF4A5B52);

  // Outline and shadow
  static const lightOutline = Color(0xFFBDC3C7);
  static const lightShadow = Color(0xFF000000);
  static const lightInversePrimary = Color(0xFF6EEAB8);

  // Secondary container
  static const lightSecondaryContainer = Color(0xFFFFF3D0);
  static const lightOnSecondaryContainer = Color(0xFF2A2A2A);
}

/// Dark mode colors with vibrant accents
class DarkModeColors {
  // Primary: Bright emerald for dark background
  static const darkPrimary = Color(0xFF34D399);
  static const darkOnPrimary = Color(0xFF003823);
  static const darkPrimaryContainer = Color(0xFF00764D);
  static const darkOnPrimaryContainer = Color(0xFFB3F0D8);

  // Secondary: Golden yellow
  static const darkSecondary = Color(0xFFFDB927);
  static const darkOnSecondary = Color(0xFF2A2A2A);

  // Tertiary: Sky blue
  static const darkTertiary = Color(0xFF38BDF8);
  static const darkOnTertiary = Color(0xFF002C40);

  // Error colors
  static const darkError = Color(0xFFFCA5A5);
  static const darkOnError = Color(0xFF7F1D1D);
  static const darkErrorContainer = Color(0xFFB91C1C);
  static const darkOnErrorContainer = Color(0xFFFEE2E2);

  // Surface and background
  static const darkSurface = Color(0xFF0F1714);
  static const darkOnSurface = Color(0xFFE8F5F0);
  static const darkSurfaceVariant = Color(0xFF1F2B26);
  static const darkOnSurfaceVariant = Color(0xFFB8C9C0);

  // Outline and shadow
  static const darkOutline = Color(0xFF5A6B62);
  static const darkShadow = Color(0xFF000000);
  static const darkInversePrimary = Color(0xFF00A86B);

  // Secondary container
  static const darkSecondaryContainer = Color(0xFF3D3000);
  static const darkOnSecondaryContainer = Color(0xFFFFF3D0);
}

/// Status colors
class StatusColors {
  static const Color pending = Colors.orange;
  static const Color approved = Colors.green;
  static const Color rejected = Colors.red;
}

/// Category colors
class CategoryColors {
  static Color getColor(String category) {
    switch (category.toLowerCase()) {
      case 'jobs':
        return const Color(0xFF00A86B);
      case 'internships':
        return const Color(0xFF8B5CF6);
      case 'housing':
        return const Color(0xFF0EA5E9);
      case 'services':
        return const Color(0xFFFDB927);
      case 'sales':
        return const Color(0xFFEC4899);
      default:
        return const Color(0xFF6B7280);
    }
  }
}

