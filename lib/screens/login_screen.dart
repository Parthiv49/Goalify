import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:goalify/screens/mainnavigation_screen.dart';
import 'package:goalify/screens/splash_screen.dart';
import 'package:google_sign_in/google_sign_in.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  Future<UserCredential> signInWithGoogle() async {
    final GoogleSignIn _googleSignIn = GoogleSignIn(
      scopes: ['email'],
      serverClientId: '112628657790548661351', // replace this
    );

    final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();

    if (googleUser == null) {
      throw FirebaseAuthException(
        code: 'ERROR_ABORTED_BY_USER',
        message: 'Sign in aborted by user',
      );
    }

    final GoogleSignInAuthentication googleAuth =
        await googleUser.authentication;

    final credential = GoogleAuthProvider.credential(
      accessToken: googleAuth.accessToken,
      idToken: googleAuth.idToken,
    );

    return await FirebaseAuth.instance.signInWithCredential(credential);
  }

  Future<void> saveUserData(UserCredential credential) async {
    final user = credential.user;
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
  Widget build(BuildContext context) {
    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            SizedBox(),
            Column(
              children: [
                Container(
                  height: 150,
                  width: 150,
                  color: Colors.blueGrey[100],
                  child: Center(child: Text("LOGO")),
                ),
                SizedBox(height: 20),
                Text("Welcome", style: TextStyle(fontSize: 32)),
              ],
            ),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: () async {
                      try {
                        final credential = await signInWithGoogle();
                        if (credential.user != null) {
                          // await saveUserData(credential);

                          // Successful sign-in
                          Navigator.pushAndRemoveUntil(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const SplashScreen(),
                            ),
                            (route) => false,
                          );
                        } else {
                          // Handle case where user is null (optional)
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text("Sign-in failed. Try again."),
                            ),
                          );
                        }
                      } catch (e) {
                        // Handle error during sign-in
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text("Error: ${e.toString()}")),
                        );
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      foregroundColor: Colors.white,
                      backgroundColor: Colors.deepPurple,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.g_mobiledata, size: 48),
                        Text("Continue with Google"),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
