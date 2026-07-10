// import 'package:flutter/material.dart';
// import 'package:getus_test/auth/auth_Aervice.dart';
// import 'package:getus_test/dashboard/dashboardscreen.dart';
// import 'package:getus_test/screens/homescreen.dart';
// // import 'package:getus_test/auth/auth_service.dart';

// class AuthGate extends StatefulWidget {
//   const AuthGate({super.key});

//   @override
//   State<AuthGate> createState() => _AuthGateState();
// }

// class _AuthGateState extends State<AuthGate> {
//   @override
//   void initState() {
//     super.initState();
//     _startCheck();
//   }

//   Future<void> _startCheck() async {
//     // AuthService.checkSession() reads the saved token from
//     // SharedPreferences and confirms it against check_session.php.
//     // Returns false if there's no token, the token is invalid,
//     // or the request fails.
//     final bool sessionValid = await AuthService.checkSession();

//     if (!mounted) return;

//     if (sessionValid) {
//       _goTo(const DashboardApp());
//     } else {
//       _goTo(const OnboardingScreen());
//     }
//   }

//   void _goTo(Widget screen) {
//     if (!mounted) return;
//     Navigator.pushReplacement(
//       context,
//       MaterialPageRoute(builder: (_) => screen),
//     );
//   }

//   @override
//   Widget build(BuildContext context) {
//     return const Scaffold(
//       backgroundColor: Colors.white,
//       body: Center(child: CircularProgressIndicator()),
//     );
//   }
// }