import 'package:flutter/material.dart';

ThemeData lightmode = ThemeData(
    brightness: Brightness.dark,
    colorScheme: ColorScheme.light(
        brightness: Brightness.dark,
        background: Colors.white,
        primary: Colors.black,
        secondary: Colors.grey.shade800,
        tertiary: Colors.grey.shade300
    )
);
ThemeData darkmode = ThemeData(
    brightness: Brightness.light,
    colorScheme: ColorScheme.dark(
        brightness: Brightness.light,
        background: Colors.black,
        primary: Colors.white,
        secondary: Colors.white70,
        tertiary: Colors.grey.shade900
    )
);