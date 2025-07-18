import 'package:flutter/material.dart';
import 'package:goalify/screens/mainnavigation_screen.dart';
import 'package:goalify/services/firebase_service.dart'; // Import the service

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  // Get an instance of the service.
  final FirebaseService _firebaseService = FirebaseService();
  bool _isSigningIn = false;

  /// Handles the sign-in button press.
  Future<void> _handleSignIn() async {
    // Show a loading indicator and prevent multiple clicks.
    setState(() => _isSigningIn = true);

    try {
      // Call the single, clean sign-in method from the service.
      final user = await _firebaseService.signInWithGoogle();

      if (user != null && mounted) {
        // If sign-in is successful, navigate to the main app screen.
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => const MainNavigationScreen()),
          (route) => false,
        );
      } else {
        // If user is null, it means sign-in was cancelled or failed.
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Sign-in was cancelled. Please try again.")),
          );
        }
      }
    } catch (e) {
      // Handle any unexpected errors.
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("An error occurred: ${e.toString()}")),
        );
      }
    } finally {
      // ALWAYS ensure the loading state is turned off.
      if (mounted) {
        setState(() => _isSigningIn = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Spacer(),
            const Icon(Icons.emoji_events, color: Colors.amberAccent, size: 100),
            const SizedBox(height: 20),
            const Text(
              "Welcome to Goalify",
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            const Text(
              "Set, track, and achieve your goals with the power of AI.",
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, color: Colors.black54),
            ),
            const Spacer(),
            
            // Show a loading indicator OR the sign-in button.
            _isSigningIn
                ? const Center(child: CircularProgressIndicator())
                : ElevatedButton.icon(
                    onPressed: _handleSignIn,
                    icon: const Icon(Icons.g_mobiledata, size: 30),
                    label: const Text("Continue with Google", style: TextStyle(fontSize: 16)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.deepPurple,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                    ),
                  ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}