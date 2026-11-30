import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'firebase_options.dart'; // <-- NEW: flutterfire configure se bani file

import 'screens/signup_screen.dart';
import 'screens/login_screen.dart';
import 'screens/customer_dashboard.dart';
import 'tailor/tailor_dashboard_screen.dart';
import 'screens/welcome_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // CHANGED: web ke liye options zaroori hain
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // NEW: web pe page refresh ke baad purana login wapas load hone ka intezar
  await FirebaseAuth.instance.authStateChanges().first;

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Smart Tailoring',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: const AuthWrapper(),
      routes: {
        '/signup': (context) => const SignupScreen(),
        '/login': (context) => const LoginScreen(),
        '/customer_dashboard': (context) => const CustomerDashboard(),
        '/tailor_dashboard': (context) => const TailorDashboardScreen(),
      },
    );
  }
}

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  Future<String?> _getUserType(String uid) async {
    final customerDoc =
        await FirebaseFirestore.instance.collection('customers').doc(uid).get();
    if (customerDoc.exists) return 'Customer';

    final tailorDoc =
        await FirebaseFirestore.instance.collection('tailors').doc(uid).get();
    if (tailorDoc.exists) return 'Tailor';

    return null;
  }

  @override
  Widget build(BuildContext context) {
    User? user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const WelcomeScreen();
    } else {
      return FutureBuilder<String?>(
        future: _getUserType(user.uid),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          } else if (snapshot.hasData) {
            if (snapshot.data == 'Tailor') {
              return const TailorDashboardScreen();
            } else {
              return const CustomerDashboard();
            }
          } else {
            // User not found in Firestore, fallback to WelcomeScreen or logout
            return const WelcomeScreen();
          }
        },
      );
    }
  }
}
