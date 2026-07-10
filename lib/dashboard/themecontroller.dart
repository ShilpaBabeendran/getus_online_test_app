// import 'package:flutter/material.dart';

// /// Simple app-wide theme controller. main.dart listens to this via
// /// ValueListenableBuilder to switch MaterialApp's themeMode, and any
// /// screen (like the dashboard) can call ThemeController.toggle() to
// /// flip between dark and light.
// class ThemeController {
//   ThemeController._();

//   static final ValueNotifier<ThemeMode> mode =
//       ValueNotifier<ThemeMode>(ThemeMode.dark);

//   static void toggle() {
//     mode.value =
//         mode.value == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
//   }

//   static bool get isDark => mode.value == ThemeMode.dark;
// }