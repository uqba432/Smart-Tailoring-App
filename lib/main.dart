import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'firebase_options.dart';
import 'screens/signup_screen.dart';
import 'screens/login_screen.dart';
import 'screens/customer_dashboard.dart';
import 'tailor/tailor_dashboard_screen.dart';
import 'screens/welcome_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  String? startupError;

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );

    await FirebaseAuth.instance.authStateChanges().first;
  } on FirebaseException catch (error) {
    debugPrint('Firebase startup error: ${error.code} - ${error.message}');
    startupError = _friendlyFirebaseMessage(error);
  } catch (error, stackTrace) {
    debugPrint('Application startup error: $error');
    debugPrintStack(stackTrace: stackTrace);

    startupError =
        'App start nahi ho saki. Internet connection check karke dobara try karein.';
  }

  runApp(SmartTailoringApp(startupError: startupError));
}

String _friendlyFirebaseMessage(FirebaseException error) {
  switch (error.code) {
    case 'network-request-failed':
    case 'unavailable':
      return 'Internet connection available nahi lag raha. Connection check karke dobara try karein.';

    case 'permission-denied':
      return 'Firebase access permission mein masla hai. Please administrator se rabta karein.';

    default:
      return 'App service se connection nahi ho saka. Thori dair baad dobara try karein.';
  }
}

class SmartTailoringApp extends StatelessWidget {
  const SmartTailoringApp({super.key, this.startupError});

  final String? startupError;

  static const Color midnight = Color(0xFF111827);
  static const Color champagne = Color(0xFFC6A56B);
  static const Color ivory = Color(0xFFF5F1E8);
  static const Color olive = Color(0xFF26352F);

  ThemeData _buildLuxuryTheme() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: champagne,
      brightness: Brightness.light,
      primary: midnight,
      secondary: champagne,
      surface: Colors.white,
      error: const Color(0xFFB42318),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: ivory,
      fontFamily: 'Georgia',

      appBarTheme: const AppBarTheme(
        backgroundColor: ivory,
        foregroundColor: midnight,
        elevation: 0,
        centerTitle: false,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: TextStyle(
          color: midnight,
          fontSize: 21,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.2,
        ),
      ),

      textTheme: const TextTheme(
        headlineLarge: TextStyle(
          color: midnight,
          fontSize: 30,
          fontWeight: FontWeight.w700,
          height: 1.15,
        ),
        headlineMedium: TextStyle(
          color: midnight,
          fontSize: 25,
          fontWeight: FontWeight.w700,
        ),
        titleLarge: TextStyle(
          color: midnight,
          fontSize: 20,
          fontWeight: FontWeight.w700,
        ),
        titleMedium: TextStyle(
          color: midnight,
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
        bodyLarge: TextStyle(
          color: Color(0xFF344054),
          fontSize: 16,
          height: 1.5,
        ),
        bodyMedium: TextStyle(
          color: Color(0xFF667085),
          fontSize: 14,
          height: 1.45,
        ),
      ),

      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        margin: EdgeInsets.zero,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: Color(0xFFEAE4D8)),
        ),
      ),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 17,
        ),
        hintStyle: const TextStyle(color: Color(0xFF98A2B3), fontSize: 14),
        labelStyle: const TextStyle(color: Color(0xFF667085), fontSize: 14),
        prefixIconColor: olive,

        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFFE4DED2)),
        ),

        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFFE4DED2)),
        ),

        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: champagne, width: 1.7),
        ),

        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFFD92D20)),
        ),

        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFFD92D20), width: 1.5),
        ),
      ),

      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: midnight,
          foregroundColor: Colors.white,
          disabledBackgroundColor: const Color(0xFF98A2B3),
          disabledForegroundColor: Colors.white,
          minimumSize: const Size.fromHeight(54),
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.3,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: midnight,
          minimumSize: const Size.fromHeight(52),
          side: const BorderSide(color: champagne, width: 1.2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),

      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: olive,
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),

      dividerTheme: const DividerThemeData(
        color: Color(0xFFEAE4D8),
        thickness: 1,
        space: 1,
      ),

      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: champagne,
      ),

      snackBarTheme: SnackBarThemeData(
        backgroundColor: midnight,
        contentTextStyle: const TextStyle(color: Colors.white, fontSize: 14),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Smart Tailoring',
      debugShowCheckedModeBanner: false,
      theme: _buildLuxuryTheme(),

      home:
          startupError != null
              ? StartupErrorScreen(message: startupError!)
              : const AuthWrapper(),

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
    final firestore = FirebaseFirestore.instance;

    final customerDoc = await firestore.collection('customers').doc(uid).get();

    if (customerDoc.exists) {
      return 'Customer';
    }

    final tailorDoc = await firestore.collection('tailors').doc(uid).get();

    if (tailorDoc.exists) {
      return 'Tailor';
    }

    return null;
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),

      builder: (context, authSnapshot) {
        if (authSnapshot.connectionState == ConnectionState.waiting) {
          return const AppLoadingScreen(
            message: 'Aapka account load ho raha hai...',
          );
        }

        if (authSnapshot.hasError) {
          debugPrint('Auth state error: ${authSnapshot.error}');

          return const StartupErrorScreen(
            message: 'Account status load nahi ho saka. Dobara try karein.',
          );
        }

        final user = authSnapshot.data;

        if (user == null) {
          return const WelcomeScreen();
        }

        return FutureBuilder<String?>(
          future: _getUserType(user.uid),

          builder: (context, roleSnapshot) {
            if (roleSnapshot.connectionState == ConnectionState.waiting) {
              return const AppLoadingScreen(
                message: 'Aapka dashboard tayyar ho raha hai...',
              );
            }

            if (roleSnapshot.hasError) {
              debugPrint('User role lookup error: ${roleSnapshot.error}');

              return const StartupErrorScreen(
                message:
                    'Account details load nahi ho sakin. Internet check karke dobara try karein.',
              );
            }

            if (roleSnapshot.data == 'Tailor') {
              return const TailorDashboardScreen();
            }

            if (roleSnapshot.data == 'Customer') {
              return const CustomerDashboard();
            }

            return const AccountSetupErrorScreen();
          },
        );
      },
    );
  }
}

class AppLoadingScreen extends StatelessWidget {
  const AppLoadingScreen({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SmartTailoringApp.midnight,

      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),

          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 76,
                height: 76,

                decoration: BoxDecoration(
                  color: SmartTailoringApp.champagne.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: SmartTailoringApp.champagne.withValues(alpha: 0.5),
                  ),
                ),

                child: const Icon(
                  Icons.content_cut_rounded,
                  color: SmartTailoringApp.champagne,
                  size: 36,
                ),
              ),

              const SizedBox(height: 26),

              const CircularProgressIndicator(
                color: SmartTailoringApp.champagne,
                strokeWidth: 2.5,
              ),

              const SizedBox(height: 18),

              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 14,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class StartupErrorScreen extends StatelessWidget {
  const StartupErrorScreen({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SmartTailoringApp.ivory,

      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),

          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),

            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.cloud_off_rounded,
                  color: SmartTailoringApp.olive,
                  size: 54,
                ),

                const SizedBox(height: 20),

                Text(
                  'Connection issue',
                  style: Theme.of(context).textTheme.headlineMedium,
                  textAlign: TextAlign.center,
                ),

                const SizedBox(height: 10),

                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),

                const SizedBox(height: 24),

                ElevatedButton.icon(
                  onPressed: () async {
                    try {
                      if (Firebase.apps.isEmpty) {
                        await Firebase.initializeApp(
                          options: DefaultFirebaseOptions.currentPlatform,
                        );
                      }

                      await FirebaseAuth.instance.authStateChanges().first;

                      if (!context.mounted) return;

                      Navigator.of(context).pushAndRemoveUntil(
                        MaterialPageRoute(builder: (_) => const AuthWrapper()),
                        (route) => false,
                      );
                    } on FirebaseException catch (error) {
                      debugPrint(
                        'Firebase retry error: ${error.code} - ${error.message}',
                      );

                      if (!context.mounted) return;

                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Connection abhi restore nahi hui. Dobara try karein.',
                          ),
                        ),
                      );
                    } catch (error) {
                      debugPrint('Startup retry error: $error');

                      if (!context.mounted) return;

                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'App dobara start nahi ho saki. Thori dair baad try karein.',
                          ),
                        ),
                      );
                    }
                  },

                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Try again'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class AccountSetupErrorScreen extends StatelessWidget {
  const AccountSetupErrorScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SmartTailoringApp.ivory,

      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),

          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),

            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.person_search_rounded,
                  size: 54,
                  color: SmartTailoringApp.olive,
                ),

                const SizedBox(height: 20),

                Text(
                  'Account details not found',
                  style: Theme.of(context).textTheme.headlineMedium,
                  textAlign: TextAlign.center,
                ),

                const SizedBox(height: 10),

                Text(
                  'Aapka account mil gaya hai, lekin Customer ya Tailor profile record nahi mila. Please support se rabta karein.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),

                const SizedBox(height: 24),

                OutlinedButton(
                  onPressed: () => FirebaseAuth.instance.signOut(),
                  child: const Text('Sign out'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
