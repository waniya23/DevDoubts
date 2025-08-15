import 'package:flutter/material.dart';
import 'package:animated_text_kit/animated_text_kit.dart';
import 'package:dev_doubts/features/onboarding/onboarding_screen.dart';
import 'package:dev_doubts/resources/auth_methods.dart';
import 'package:dev_doubts/features/home/home_screen.dart';
import 'package:dev_doubts/features/auth/sign_in_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(seconds: 4), () {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => StreamBuilder(
            stream: AuthMethods().authChanges,
            builder: (context, snapshot) {
              // Still waiting for Firebase to tell us the auth state
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              // User is signed in
              if (snapshot.hasData) {
                return const HomeScreen();
              }

              // User is not signed in → Onboarding first, then login
              return const OnboardingScreen();
              // You can also directly return LoginScreen() if you want to skip onboarding
              // return const LoginScreen();
            },
          ),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;

    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.bug_report_rounded, size: 80, color: primary),
            const SizedBox(height: 25),
            DefaultTextStyle(
              style: TextStyle(
                fontSize: 28.0,
                fontWeight: FontWeight.bold,
                color: primary,
              ),
              child: AnimatedTextKit(
                totalRepeatCount: 1,
                animatedTexts: [
                  TypewriterAnimatedText(
                    'DevDoubts',
                    speed: const Duration(milliseconds: 220),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
