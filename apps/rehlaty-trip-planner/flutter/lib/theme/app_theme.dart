import "package:flutter/material.dart";

/// هوية رحلتي: أزرق سماوي مع رملي دافي — بحر وسفر.
class AppTheme {
  static const Color seed = Color(0xFF0288D1);
  static const Color sand = Color(0xFFD9A441);

  static ThemeData light() => _base(Brightness.light);
  static ThemeData dark() => _base(Brightness.dark);

  static ThemeData _base(Brightness brightness) {
    final scheme = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: brightness,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      cardTheme: CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        filled: true,
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
      ),
    );
  }
}

/// تدرجات أغلفة الرحلات (من غير صور خارجية).
const List<List<Color>> tripCoverGradients = [
  [Color(0xFF0288D1), Color(0xFF26C6DA)], // سماوي / بحر
  [Color(0xFFD9A441), Color(0xFFEF6C00)], // رملي / غروب
  [Color(0xFF00897B), Color(0xFF66BB6A)], // أخضر طبيعة
  [Color(0xFF5E35B1), Color(0xFFAB47BC)], // بنفسجي
  [Color(0xFFC62828), Color(0xFFFF7043)], // أحمر دافي
];

List<Color> coverGradient(int colorIndex) =>
    tripCoverGradients[colorIndex.abs() % tripCoverGradients.length];

IconData iconForExpenseCategory(String category) {
  switch (category) {
    case "إقامة":
      return Icons.hotel;
    case "مواصلات":
      return Icons.directions_bus;
    case "أكل وشرب":
      return Icons.restaurant;
    case "أنشطة وجولات":
      return Icons.attractions;
    case "تسوق وهدايا":
      return Icons.shopping_bag;
    default:
      return Icons.category;
  }
}

IconData iconForPackingCategory(String category) {
  switch (category) {
    case "ملابس":
      return Icons.checkroom;
    case "مستندات وفلوس":
      return Icons.badge;
    case "إلكترونيات":
      return Icons.devices;
    case "عناية شخصية":
      return Icons.spa;
    default:
      return Icons.luggage;
  }
}
