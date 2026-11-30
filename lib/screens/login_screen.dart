import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();

  bool _isLoading = false; // <-- Loading state

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  // Generic error dialog
  void _showError(String message, {List<Widget>? actions}) {
    if (!mounted) return;
    showDialog(
      context: context,
      builder:
          (_) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: const Text('Error'),
            content: Text(message),
            actions:
                actions ?? // Use provided actions or default 'OK' button
                [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('OK'),
                  ),
                ],
          ),
    );
  }

  // Generic success dialog
  void _showSuccess(String message, {VoidCallback? onDismiss}) {
    if (!mounted) return;
    showDialog(
      context: context,
      builder:
          (_) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: const Text('Success'),
            content: Text(message),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                  onDismiss?.call(); // Call the dismiss callback if provided
                },
                child: const Text('OK'),
              ),
            ],
          ),
    );
  }

  // Function to resend verification email
  Future<void> _resendVerificationEmail(User? user) async {
    if (user == null) {
      _showError("No user signed in to resend verification email.");
      return;
    }
    setState(() => _isLoading = true);
    try {
      await user.sendEmailVerification();
      _showSuccess("A new verification link has been sent to ${user.email}.");
    } catch (e) {
      print("Error resending verification email: $e");
      _showError(
        "Failed to resend verification email. Please try again later.",
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  // Navigates to the correct dashboard based on userType
  void _navigateToDashboard(String userType) {
    if (!mounted) return;
    final route =
        userType == 'Customer' ? '/customer_dashboard' : '/tailor_dashboard';
    Navigator.pushReplacementNamed(context, route);
  }

  Future<void> login() async {
    final email = emailController.text.trim();
    final password = passwordController.text;

    if (email.isEmpty || password.isEmpty) {
      _showError("Please enter both email and password.");
      return;
    }

    setState(() {
      _isLoading = true; // Start loading
    });

    try {
      // 1. Attempt to sign in with Firebase Auth
      UserCredential userCredential = await FirebaseAuth.instance
          .signInWithEmailAndPassword(email: email, password: password);

      User? user = userCredential.user;

      if (user == null) {
        _showError("Login failed. User not found.");
        return;
      }

      // 2. IMPORTANT: Reload the user's data from Firebase Auth
      // This fetches the latest emailVerified status from Firebase's servers.
      await user.reload();
      // After reload, get the updated user object from FirebaseAuth.instance.currentUser
      user =
          FirebaseAuth
              .instance
              .currentUser; // Update the 'user' variable with the reloaded user

      // 3. Check email verification status
      if (user != null && user.emailVerified) {
        // Email is verified! Now, check and potentially update Firestore.
        print("User logged in and email is verified. Checking Firestore...");

        // Fetch the user's document from Firestore to get their 'userType'
        String? userType;
        DocumentSnapshot? userDoc;

        // Try fetching from 'customers' collection
        userDoc =
            await FirebaseFirestore.instance
                .collection('customers')
                .doc(user.uid)
                .get();
        if (!userDoc.exists) {
          // If not found as customer, try fetching from 'tailors' collection
          userDoc =
              await FirebaseFirestore.instance
                  .collection('tailors')
                  .doc(user.uid)
                  .get();
        }

        if (userDoc.exists && userDoc.data() != null) {
          userType = (userDoc.data() as Map<String, dynamic>)['userType'];

          // Update the emailVerified status in Firestore if it's currently false
          if ((userDoc.data() as Map<String, dynamic>)['emailVerified'] ==
              false) {
            print("Updating Firestore emailVerified status for ${user.uid}");
            await userDoc.reference.update({'emailVerified': true});
          }
        } else {
          // This case means a user exists in Firebase Auth but not in your Firestore 'customers' or 'tailors' collection.
          // This should ideally not happen if your signup process is robust.
          // You might choose to:
          // a) Create the Firestore document now (if this is a legitimate flow, e.g., migrated user)
          // b) Treat it as an error, indicating data inconsistency.
          print(
            "Firestore user document not found for ${user.uid}. Assuming default user type for now.",
          );
          // For simplicity, we'll default to 'Customer' and create the record.
          // In a real app, you might have a dedicated onboarding for this.
          userType = 'Customer'; // Default if not found in Firestore
          await FirebaseFirestore.instance
              .collection('${userType.toLowerCase()}s')
              .doc(user.uid)
              .set(
                {
                  'uid': user.uid,
                  'name':
                      user.displayName ??
                      email.split('@')[0], // Use part of email as name
                  'email': user.email,
                  'userType': userType,
                  'createdAt': Timestamp.now(),
                  'emailVerified':
                      true, // Directly set to true as Firebase Auth confirms it
                },
                SetOptions(merge: true),
              ); // Use merge: true to avoid overwriting existing fields if they exist
        }

        // Navigate to the appropriate dashboard
        if (userType != null) {
          _navigateToDashboard(userType);
        } else {
          _showError("Could not determine user type. Please contact support.");
          await FirebaseAuth.instance
              .signOut(); // Sign out if type cannot be determined
        }
      } else if (user != null && !user.emailVerified) {
        // Email is NOT verified, prevent login and show options
        _showError(
          "Your email address is not verified. Please check your inbox for a verification link.",
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context); // Dismiss current error dialog
                _resendVerificationEmail(user); // Call resend logic
              },
              child: const Text('Resend Email'),
            ),
            TextButton(
              onPressed: () async {
                Navigator.pop(context); // Dismiss current error dialog
                await FirebaseAuth.instance.signOut(); // Force sign out
              },
              child: const Text('OK'),
            ),
          ],
        );
        // It's good practice to sign out the user if they can't proceed
        await FirebaseAuth.instance.signOut();
      } else {
        // This case is unlikely if user is not null, but as a fallback
        _showError("Login failed. User data is incomplete.");
        await FirebaseAuth.instance.signOut();
      }
    } on FirebaseAuthException catch (e) {
      String errorMessage = "Login failed. Please try again.";
      if (e.code == 'user-not-found' ||
          e.code == 'wrong-password' ||
          e.code == 'invalid-credential') {
        errorMessage = 'Invalid email or password.';
      } else if (e.code == 'invalid-email') {
        errorMessage = 'The email address is not valid.';
      } else if (e.code == 'user-disabled') {
        errorMessage = 'This account has been disabled.';
      }
      _showError(errorMessage);
      await FirebaseAuth.instance.signOut(); // Sign out on auth errors
    } catch (e) {
      print("Login error: $e"); // Log unexpected errors
      _showError("Login failed due to an unexpected error. Please try again.");
      await FirebaseAuth.instance.signOut(); // Sign out on unexpected errors
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false; // Stop loading
        });
      }
    }
  }

  Future<void> loginWithGoogle() async {
    setState(() {
      _isLoading = true; // Start loading
    });

    try {
      UserCredential userCredential;

      if (kIsWeb) {
        // ---------- WEB: Firebase ka popup ----------
        final provider = GoogleAuthProvider();
        // Har dafa account chunne ka option dikhayen
        provider.setCustomParameters({'prompt': 'select_account'});
        userCredential = await FirebaseAuth.instance.signInWithPopup(provider);
      } else {
        // ---------- ANDROID / iOS: purana tareeqa ----------
        // Sign out to ensure Google account picker is shown every time
        await GoogleSignIn().signOut();
        await FirebaseAuth.instance.signOut();

        final GoogleSignInAccount? googleUser = await GoogleSignIn().signIn();

        if (googleUser == null) {
          // User cancelled the Google sign-in
          return;
        }

        final GoogleSignInAuthentication googleAuth =
            await googleUser.authentication;

        final credential = GoogleAuthProvider.credential(
          accessToken: googleAuth.accessToken,
          idToken: googleAuth.idToken,
        );

        userCredential = await FirebaseAuth.instance.signInWithCredential(
          credential,
        );
      }

      User? user = userCredential.user;
      if (user == null) {
        _showError("Google sign-in failed. User not found.");
        return;
      }

      // For Google sign-in, emailVerified is usually true immediately
      if (!user.emailVerified) {
        // This case is rare for Google sign-in, but good to check
        print("Google user email not verified, something is off.");
        _showError(
          "Your Google account email is not verified. Please contact support.",
        );
        await FirebaseAuth.instance.signOut();
        return;
      }

      // Check Firestore collections to determine user type and create if new
      String? userType;
      DocumentSnapshot? userDoc;

      userDoc =
          await FirebaseFirestore.instance
              .collection('customers')
              .doc(user.uid)
              .get();
      if (!userDoc.exists) {
        userDoc =
            await FirebaseFirestore.instance
                .collection('tailors')
                .doc(user.uid)
                .get();
      }

      if (userDoc.exists && userDoc.data() != null) {
        userType = (userDoc.data() as Map<String, dynamic>)['userType'];

        // Also update emailVerified in Firestore for Google users if it's somehow false
        if ((userDoc.data() as Map<String, dynamic>)['emailVerified'] ==
            false) {
          print(
            "Updating Firestore emailVerified status for Google user ${user.uid}",
          );
          await userDoc.reference.update({'emailVerified': true});
        }
      } else {
        // NEW USER: Firestore mein record nahi hai, yani pehle sign up nahi kiya.
        final bool isNewAccount =
            userCredential.additionalUserInfo?.isNewUser ?? false;

        if (isNewAccount) {
          // Google sign-in ne abhi abhi naya Auth account bana diya hai, usay hata dein
          try {
            await user.delete();
          } catch (e) {
            print("Could not delete temporary Google account: $e");
          }
        }

        await FirebaseAuth.instance.signOut();
        if (!kIsWeb) {
          try {
            await GoogleSignIn().signOut();
          } catch (_) {}
        }

        if (!mounted) return;
        // Message dikhayen aur seedha Sign Up screen khol dein
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              "You don't have an account yet. Please sign up first.",
            ),
            duration: Duration(seconds: 4),
          ),
        );
        Navigator.pushReplacementNamed(context, '/signup');
        return;
      }

      if (userType != null) {
        _navigateToDashboard(userType);
      } else {
        _showError(
          "Could not determine user type for Google login. Please contact support.",
        );
        await FirebaseAuth.instance.signOut();
      }
    } catch (e) {
      // Web pe user popup band kar de to error dikhane ki zaroorat nahi
      if (e is FirebaseAuthException &&
          (e.code == 'popup-closed-by-user' ||
              e.code == 'cancelled-popup-request')) {
        return;
      }

      print("Google sign-in error: $e");
      String errorMessage = "Google sign-in failed. Please try again.";
      if (e is FirebaseAuthException) {
        if (e.code == 'account-exists-with-different-credential') {
          errorMessage =
              'An account already exists with this email address but a different sign-in method. Please use the original sign-in method.';
        } else if (e.code == 'popup-blocked') {
          errorMessage =
              'Popup was blocked by your browser. Please allow popups and try again.';
        } else if (e.code == 'unauthorized-domain') {
          errorMessage =
              'This website domain is not authorized in Firebase. Please contact support.';
        }
      }
      _showError(errorMessage);
      await FirebaseAuth.instance.signOut(); // Sign out on error
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false; // Stop loading
        });
      }
    }
  }

  // Helper function for consistent InputDecoration styling
  InputDecoration _inputDecoration(String label, IconData icon) {
    return InputDecoration(
      prefixIcon: Icon(icon),
      hintText: label,
      filled: false,
      contentPadding: const EdgeInsets.symmetric(vertical: 12.0),
      border: InputBorder.none,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Container(
            color: Colors.cyan,
            padding: const EdgeInsets.symmetric(horizontal: 30),
            child: Center(
              child: SingleChildScrollView(
                // Web pe form zyada chauda na ho, is liye width limit
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Column(
                    children: [
                      Image.asset('assets/icons/scissorrr.png', height: 100),
                      const SizedBox(height: 20),
                      const Text(
                        "Login",
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 30),
                      // Email TextField wrapped in a Container
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: TextField(
                          controller: emailController,
                          decoration: _inputDecoration('Email', Icons.email),
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                        ),
                      ),
                      const SizedBox(height: 20),
                      // Password TextField wrapped in a Container
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: TextField(
                          controller: passwordController,
                          obscureText: true,
                          decoration: _inputDecoration('Password', Icons.lock),
                          textInputAction: TextInputAction.done,
                          onSubmitted: (_) => _isLoading ? null : login(),
                        ),
                      ),
                      const SizedBox(height: 40),
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : login,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.blue,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(30),
                            ),
                          ),
                          child: const Text(
                            'Login',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Google Sign-In Button
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton.icon(
                          onPressed: _isLoading ? null : loginWithGoogle,
                          icon: Image.asset(
                            'assets/icons/google.png',
                            height: 24,
                            width: 24,
                          ),
                          label: const Text(
                            'Sign in with Google',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                              color: Colors.black87,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(30),
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 20),
                      TextButton(
                        onPressed: () {
                          Navigator.pushReplacementNamed(context, '/signup');
                        },
                        child: const Text(
                          "Don't have an account? Sign Up",
                          style: TextStyle(color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // Loading overlay
          if (_isLoading)
            Container(
              color: Colors.black.withOpacity(0.5),
              child: const Center(
                child: CircularProgressIndicator(color: Colors.white),
              ),
            ),
        ],
      ),
    );
  }
}
