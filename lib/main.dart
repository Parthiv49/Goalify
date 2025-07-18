import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:goalify/firebase_options.dart';
import 'package:goalify/providers/user_provider.dart'; // Assuming you have created this file
import 'package:goalify/screens/splash_screen.dart';
import 'package:provider/provider.dart';

void main() {
  // We don't need async/await here because the FutureBuilder will handle it.
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  // This Future will hold the state of our Firebase initialization.
  // It's created only ONCE when this State object is created.
  final Future<FirebaseApp> _initialization = Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      // The FutureBuilder will watch the _initialization Future.
      future: _initialization,
      builder: (context, snapshot) {
        
        // 1. If the snapshot has an error (e.g., misconfigured Firebase), show an error screen.
        if (snapshot.hasError) {
          return MaterialApp(
            home: Scaffold(
              body: Center(
                child: Text('Error initializing Firebase: ${snapshot.error}'),
              ),
            ),
          );
        }

        // 2. If the Future has completed successfully, build the main application
        //    with the Provider setup.
        if (snapshot.connectionState == ConnectionState.done) {
          return ChangeNotifierProvider(
            create: (context) => UserProvider(),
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

        // 3. While the Future is running, show a simple loading indicator.
        return const MaterialApp(
          home: Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          ),
        );
      },
    );
  }
}