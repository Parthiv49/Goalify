import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:goalify/config.dart';
import 'package:goalify/firebase_options.dart';
import 'package:goalify/providers/gamification_provider.dart';
import 'package:goalify/providers/goal_provider.dart';
import 'package:goalify/providers/user_provider.dart';
import 'package:goalify/screens/splash_screen.dart';
import 'package:goalify/services/dialog_service.dart';
import 'package:goalify/services/firebase_msg.dart';
import 'package:provider/provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Validate the API key before running the app

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Enable Firestore offline persistence
  FirebaseFirestore.instance.settings = const Settings(
    persistenceEnabled: true,
  );

  await FirebaseMsg.initFCM();
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // When the app is resumed, refresh the motivational message
      final userProvider = Provider.of<UserProvider>(context, listen: false);
      userProvider.fetchMotivationalMessage();
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => UserProvider(), lazy: true),
        ChangeNotifierProvider(create: (_) => GoalProvider(), lazy: true),
        ChangeNotifierProvider(create: (_) => GamificationProvider(), lazy: true),
      ],
      child: MaterialApp(
        navigatorKey: DialogService.navigatorKey,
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
