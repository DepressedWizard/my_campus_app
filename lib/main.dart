import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart'; // <-- 1. ADDED THIS IMPORT

import 'auth_gatekeeper.dart'; 
import 'presentation/screens/shared/login_screen.dart';

// --- 2. ADDED BACKGROUND HANDLER ---
// This MUST be a top-level function (outside of any class) so it runs when the app is closed!
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // We have to initialize Firebase inside the background handler too
  await Firebase.initializeApp(
    options: const FirebaseOptions(
      apiKey:  "AIzaSyALMIkZoYu9bbV1WNx16251wuoUrwdvKmg",
      appId:"1:750654367975:android:cc12e025176848bdfbda42",
      messagingSenderId: "750654367975",
      projectId: "mycampusapp-68492", 
    ),
  );
  print("Handling a background message: ${message.messageId}");
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // THE SILVER BULLET: We are handing Firebase the keys directly!
  await Firebase.initializeApp(
    options: const FirebaseOptions(
      apiKey:  "AIzaSyALMIkZoYu9bbV1WNx16251wuoUrwdvKmg",
      appId:"1:750654367975:android:cc12e025176848bdfbda42",
      messagingSenderId: "750654367975",
      projectId: "mycampusapp-68492", 
    ),
  );

  // --- 3. START THE NOTIFICATION ENGINE ---
  // A. Register the background handler
  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

  // B. Request permissions (Pops up "Allow Notifications?" on the user's phone)
  FirebaseMessaging messaging = FirebaseMessaging.instance;
  await messaging.requestPermission(
    alert: true,
    badge: true,
    sound: true,
  );

  // C. Subscribe this specific phone to the broadcast channel!
  await messaging.subscribeToTopic('announcements');
  
  runApp(const MyCampusApp());
}

class MyCampusApp extends StatelessWidget {
  const MyCampusApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'My Campus',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      // --- THE AUTH GATE ---
      // This listens to Firebase. If a user is logged in, it sends them straight
      // to the Main Screen. If not, it sends them to the Login Screen.
      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) {
          // If Firebase is still checking, show a loading circle
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(body: Center(child: CircularProgressIndicator()));
          }
          
          // If we found a logged-in user, send them to the Gatekeeper to check their role!
          if (snapshot.hasData) {
            return const AuthGatekeeper(); 
          }
          
          // Otherwise, show the Login Screen
          return const LoginScreen();
        },
      ),
    );
  }
}