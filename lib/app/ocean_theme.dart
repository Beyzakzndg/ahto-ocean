import 'package:material_ui/material_ui.dart';

abstract final class OceanColors {
  static const deep = Color(0xFF063F6B);
  static const ocean = Color(0xFF087DA1);
  static const aqua = Color(0xFF38D5C5);
  static const coral = Color(0xFFFF765F);
  static const orange = Color(0xFFFF9E36);
  static const yellow = Color(0xFFFFD85B);
  static const cream = Color(0xFFFFF6DC);
  static const ink = Color(0xFF123D57);
}

abstract final class OceanTheme {
  static ThemeData get data => ThemeData(
    colorScheme: ColorScheme.fromSeed(
      seedColor: OceanColors.aqua,
      brightness: Brightness.light,
    ),
    scaffoldBackgroundColor: OceanColors.deep,
    fontFamily: 'Arial Rounded MT Bold',
    textTheme: const TextTheme(
      displaySmall: TextStyle(
        color: Colors.white,
        fontWeight: FontWeight.w900,
        letterSpacing: 0.2,
      ),
      headlineMedium: TextStyle(
        color: Colors.white,
        fontWeight: FontWeight.w900,
      ),
      titleLarge: TextStyle(
        color: OceanColors.ink,
        fontWeight: FontWeight.w900,
      ),
      bodyLarge: TextStyle(color: OceanColors.ink, fontWeight: FontWeight.w700),
    ),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
      },
    ),
  );
}
