import 'package:flutter/material.dart';
import 'package:goalify/screens/dashboard_screen.dart';
import 'package:goalify/screens/login_screen.dart';
import 'package:goalify/screens/mainnavigation_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  int user = 1;

  void openLogin() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) {
          return LoginScreen();
        },
      ),
    );
  }

  void openMainNavigation() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) {
          return MainNavigationScreen();
        },
      ),
    );
  }

  @override
  void initState() {
    Future.delayed(Duration(seconds: 1), () {
      if (user == 1) {
        openLogin();
      } else {
        openMainNavigation();
      }
    });

    // TODO: implement initState
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        height: double.infinity,
        width: double.infinity,
        color: Colors.blueGrey[400],
        child: Center(child: Text("Welcome...")),
      ),
    );
  }
}
