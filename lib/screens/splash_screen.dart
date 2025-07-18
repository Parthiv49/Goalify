import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:goalify/providers/user_provider.dart';
import 'package:goalify/screens/login_screen.dart';
import 'package:goalify/screens/mainnavigation_screen.dart';
import 'package:provider/provider.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  void checkUserStatus() async {
    await Future.delayed(const Duration(seconds: 2)); // Splash delay (optional)
    User? user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      // Not signed in → go to Login
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const LoginScreen()),
      );
    } else {
      await saveUserData();

      Provider.of<UserProvider>(context, listen: false).getData();

      // Signed in → go to Dashboard
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const MainNavigationScreen()),
      );
    }
  }

  Future<void> saveUserData() async {
    User? user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      var db = FirebaseFirestore.instance;

      Map<String, dynamic> userData = {
        'uid': user.uid.toString(),
        'displayName': user.displayName,
        'email': user.email,
        'isPremium': false,
        'displayPicture': user.photoURL,
        'premiumStartDate': null,
        'premiumEndDate': null,
      };

      try {
        await db
            .collection('users')
            .doc(user.uid.toString())
            .set(userData, SetOptions(merge: true));
      } catch (e) {
        print("Error saving user data: $e");
      }
    }
  }

  @override
  void initState() {
    super.initState();
    checkUserStatus();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        height: double.infinity,
        width: double.infinity,
        color: Colors.blueGrey[400],
        child: const Center(
          child: Text(
            "Welcome...",
            style: TextStyle(fontSize: 24, color: Colors.white),
          ),
        ),
      ),
    );
  }
}
