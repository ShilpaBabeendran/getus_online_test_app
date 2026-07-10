import 'package:flutter/material.dart';
import 'package:getus_test/screens/authgate.dart';
import 'package:getus_test/screens/homescreen.dart';

// adjust path to wherever AuthGate lives

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _startSplash();
  }

  //----------------------------------------------------------
  // Splash — no login check, no server call, no branching here.
  // Shows the splash briefly, then hands off to AuthGate, which
  // decides Dashboard (logged in + PHP session still valid) vs
  // Onboarding (not logged in, or session expired) — see
  // authgate.dart for the actual verification logic.
  //----------------------------------------------------------

  Future<void> _startSplash() async {
    await Future.delayed(const Duration(seconds: 1));
    if (!mounted) return;

    Navigator.pushReplacement(
      context,
      // MaterialPageRoute(builder: (_) => const AuthGate()),
      MaterialPageRoute(builder: (_) => const OnboardingScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset("assets/images/logo.png", height: 140),
            const Text(
              "Welcome",
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Color(0xFF9BB6CC),
              ),
            ),
            const SizedBox(height: 50),
            const CircularProgressIndicator(),
          ],
        ),
      ),
    );
  }
}