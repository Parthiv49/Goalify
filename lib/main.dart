import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:goalify/firebase_options.dart';
import 'package:goalify/providers/goal_provider.dart';
import 'package:goalify/providers/user_provider.dart';
import 'package:goalify/screens/splash_screen.dart';
import 'package:goalify/services/firebase_msg.dart';
import 'package:provider/provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );


  await FirebaseMsg.initFCM();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => UserProvider()),
        ChangeNotifierProvider(create: (_) => GoalProvider()),
      ],
      child: MaterialApp(
        title: 'Goalify',
        theme: ThemeData(
          fontFamily: "Poppins",
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        ),
        debugShowCheckedModeBanner: false,
        home: const SplashScreen(),
      ),
    );
  }
}
