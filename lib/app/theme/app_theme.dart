import 'package:flutter/material.dart';

ThemeData traceTheme(Brightness b) {
  final dark = b == Brightness.dark;
  final paper = Color(dark ? 0xFF171A18 : 0xFFF7F5EF);
  final rule = Color(dark ? 0xFF343935 : 0xFFDDDAD0);
  return ThemeData(
    colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF2F5541), brightness: b)
        .copyWith(
            primary: Color(dark ? 0xFF9CC5AA : 0xFF2F5541),
            secondary: const Color(0xFFA9B8A4),
            surface: paper,
            onSurface: Color(dark ? 0xFFE8E6DF : 0xFF232624)),
    scaffoldBackgroundColor: paper,
    appBarTheme: AppBarTheme(backgroundColor: paper, centerTitle: false),
    dividerColor: rule,
    inputDecorationTheme: InputDecorationTheme(
        enabledBorder:
            UnderlineInputBorder(borderSide: BorderSide(color: rule))),
  );
}
