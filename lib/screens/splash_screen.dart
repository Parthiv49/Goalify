import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:goalify/screens/login_screen.dart';
import 'package:goalify/screens/mainnavigation_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    // Start the navigation process when the screen is first built.
    _navigateUser();
  }

  /// This method handles the core logic of the splash screen.
  void _navigateUser() async {
    // A delay to show the splash screen for a set amount of time.
    await Future.delayed(const Duration(seconds: 3));

    // After the delay, check the current authentication state.
    User? user = FirebaseAuth.instance.currentUser;

    // IMPORTANT: Check if the widget is still in the tree before navigating.
    // This prevents errors if the user navigates away while the future is delayed.
    if (!mounted) return;

    // Navigate based on whether a user is logged in.
    if (user == null) {
      // Not signed in -> go to LoginScreen
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const LoginScreen()),
      );
    } else {
      // Signed in -> go to MainNavigationScreen
      // The UserProvider will handle loading data automatically in the background.
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const MainNavigationScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // A more visually appealing and branded splash screen UI.
    return Scaffold(
      backgroundColor: Colors.black,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.emoji_events, color: Colors.amberAccent, size: 80),
            const SizedBox(height: 20),
            const Text(
              "Goalify",
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              "Your AI-Powered Goal Companion",
              style: TextStyle(fontSize: 16, color: Colors.white70),
            ),
          ],
        ),
      ),
    );
  }
}