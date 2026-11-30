import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:form_validator/form_validator.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final TextEditingController nameController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  String userType = 'Customer';
  bool isLoading = false;

  // Define a validator using the form_validator package
  // Enhanced email validation:
  // 1. Basic email format check
  // 2. Custom check for common email domains by explicitly checking the domain part
  final _emailValidator =
      ValidationBuilder()
          .email() // Ensures a basic email format (e.g., contains @ and a dot in domain)
          .add((value) {
            // Custom validation function to check the domain part
            if (value == null || value.isEmpty) {
              return null; // Let the .email() validator handle initial emptiness or null.
            }

            final parts = value.split('@');
            if (parts.length != 2) {
              return 'Invalid email format.'; // Should ideally be caught by .email()
            }

            final domain =
                parts[1]
                    .toLowerCase(); // Extract the domain and convert to lowercase

            // Define a set of allowed common email domains
            const allowedDomains = {
              'gmail.com',
              'yahoo.com',
              'outlook.com',
              'hotmail.com',
              'aol.com',
              'protonmail.com',
              'icloud.com',
              'zoho.com',
              'yandex.com',
              'mail.com',
              'live.com',
              'bing.com',
              // Add other common domains if needed, e.g., 'yourcompany.com'
            };

            if (!allowedDomains.contains(domain)) {
              return 'Please enter a valid email from a common provider (e.g., gmail.com, yahoo.com).';
            }
            return null; // Return null if validation passes
          })
          .build();

  @override
  void initState() {
    super.initState();
    // Ensure the user is signed out when they land on the signup screen
    FirebaseAuth.instance.signOut();
    if (!kIsWeb) {
      GoogleSignIn().signOut();
    }
  }

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  void signUp() async {
    final name = nameController.text.trim();
    final email = emailController.text.trim();
    final password = passwordController.text;

    if (name.isEmpty || email.isEmpty || password.isEmpty) {
      _showError("Please fill in all fields.");
      return;
    }

    // Use the package's validator for basic format validation AND common domain check
    final emailError = _emailValidator(email);
    if (emailError != null) {
      _showError(emailError); // The package now provides the custom message
      return;
    }

    setState(() => isLoading = true);

    try {
      UserCredential userCredential = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(email: email, password: password);

      User? user = userCredential.user;
      if (user != null) {
        // Send email verification to the user
        await user.sendEmailVerification();

        await user.updateDisplayName('$name - $userType');

        // Store user data in Firestore
        await FirebaseFirestore.instance
            .collection('${userType.toLowerCase()}s')
            .doc(user.uid)
            .set({
              'uid': user.uid,
              'name': name,
              'email': email,
              'userType': userType,
              'createdAt': Timestamp.now(),
              'emailVerified': user.emailVerified, // Will be false initially
            });

        // Verify hone se pehle user ko logged-in na rehne dein
        // (warna web pe page refresh karne par seedha dashboard khul sakta hai)
        await FirebaseAuth.instance.signOut();

        // Inform the user to check their email, phir login screen pe bhejein
        _showSuccess(
          "A verification link has been sent to $email. Please verify your email to continue.",
          onDismiss: () {
            if (!mounted) return;
            Navigator.pushReplacementNamed(context, '/login');
          },
        );
      } else {
        _showError("Signup failed. User not created.");
      }
    } on FirebaseAuthException catch (e) {
      String errorMessage = "Signup failed. Please try again.";
      if (e.code == 'weak-password') {
        errorMessage = 'The password provided is too weak.';
      } else if (e.code == 'email-already-in-use') {
        errorMessage = 'The account already exists for that email.';
      } else if (e.code == 'invalid-email') {
        errorMessage =
            'The email address is not valid.'; // This often means Firebase's internal format check failed.
      }
      _showError(errorMessage);
    } catch (e) {
      _showError("Signup failed due to an unexpected error. Please try again.");
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  Future<void> signUpWithGoogle() async {
    setState(() => isLoading = true);

    try {
      UserCredential userCredential;

      if (kIsWeb) {
        // ---------- WEB: Firebase ka popup ----------
        final provider = GoogleAuthProvider();
        provider.setCustomParameters({'prompt': 'select_account'});
        userCredential = await FirebaseAuth.instance.signInWithPopup(provider);
      } else {
        // ---------- ANDROID / iOS: purana tareeqa ----------
        final GoogleSignInAccount? googleUser = await GoogleSignIn().signIn();
        if (googleUser == null) {
          return; // user ne cancel kar diya (finally mein loading band ho jayegi)
        }

        final GoogleSignInAuthentication googleAuth =
            await googleUser.authentication;

        final AuthCredential credential = GoogleAuthProvider.credential(
          accessToken: googleAuth.accessToken,
          idToken: googleAuth.idToken,
        );

        userCredential = await FirebaseAuth.instance.signInWithCredential(
          credential,
        );
      }

      final User? user = userCredential.user;

      if (user == null) {
        _showError("Google sign up failed. User not created.");
        return;
      }

      final uid = user.uid;

      // Dono collections check karein (customers aur tailors)
      final customerDoc =
          await FirebaseFirestore.instance
              .collection('customers')
              .doc(uid)
              .get();
      final tailorDoc =
          await FirebaseFirestore.instance.collection('tailors').doc(uid).get();

      if (customerDoc.exists || tailorDoc.exists) {
        final existingUserType = customerDoc.exists ? 'Customer' : 'Tailor';

        if (existingUserType == userType) {
          _showError(
            "You already have an account as a $userType with this Google account. Please login instead.",
          );
        } else {
          _showError(
            "You already have an account as a $existingUserType with this Google account. Please login or use a different Google account.",
          );
        }

        await FirebaseAuth.instance
            .signOut(); // Sign out the current Google user
        if (!kIsWeb) {
          await GoogleSignIn().signOut(); // Sign out from Google
        }
        return;
      }

      // New Google sign-up: Firestore mein record banayein
      final userCollection = FirebaseFirestore.instance.collection(
        '${userType.toLowerCase()}s',
      );

      await userCollection.doc(uid).set({
        'uid': uid,
        'name': user.displayName ?? nameController.text.trim(),
        'email': user.email,
        'userType': userType,
        'createdAt': Timestamp.now(),
        'emailVerified':
            user.emailVerified, // Google emails are generally pre-verified
      });

      String displayNameToSet = user.displayName ?? nameController.text.trim();
      if (displayNameToSet.isNotEmpty) {
        await user.updateDisplayName('$displayNameToSet - $userType');
      } else {
        await user.updateDisplayName('User - $userType');
      }

      _navigateToDashboard(); // Google users can go directly to dashboard
    } on FirebaseAuthException catch (e) {
      // Web pe user popup band kar de to error dikhane ki zaroorat nahi
      if (e.code == 'popup-closed-by-user' ||
          e.code == 'cancelled-popup-request') {
        return;
      }

      if (e.code == 'account-exists-with-different-credential') {
        _showError("This email is already in use with another sign-in method.");
      } else if (e.code == 'popup-blocked') {
        _showError(
          "Popup was blocked by your browser. Please allow popups and try again.",
        );
      } else if (e.code == 'unauthorized-domain') {
        _showError(
          "This website domain is not authorized in Firebase. Please contact support.",
        );
      } else {
        _showError("Google sign up failed: ${e.message}. Please try again.");
      }
    } catch (e) {
      _showError("Google sign up failed. Please try again.");
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  void _navigateToDashboard() {
    if (!mounted) return;
    final route =
        userType == 'Customer' ? '/customer_dashboard' : '/tailor_dashboard';
    Navigator.pushReplacementNamed(context, route);
  }

  // Generic error dialog
  void _showError(String message) {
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
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('OK'),
              ),
            ],
          ),
    );
  }

  // Success dialog (OK dabane ke baad onDismiss chalta hai)
  void _showSuccess(String message, {VoidCallback? onDismiss}) {
    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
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
                  onDismiss?.call();
                },
                child: const Text('OK'),
              ),
            ],
          ),
    );
  }

  InputDecoration inputDecoration(String label, IconData icon) {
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
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Image.asset('assets/icons/scissorrr.png', height: 100),
                      const SizedBox(height: 20),
                      const Text(
                        "Sign Up",
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 30),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: userType,
                            isExpanded: true,
                            icon: const Icon(Icons.arrow_drop_down),
                            items: const [
                              DropdownMenuItem(
                                value: 'Customer',
                                child: Row(
                                  children: [
                                    Icon(Icons.person),
                                    SizedBox(width: 10),
                                    Text('Customer'),
                                  ],
                                ),
                              ),
                              DropdownMenuItem(
                                value: 'Tailor',
                                child: Row(
                                  children: [
                                    Icon(Icons.cut),
                                    SizedBox(width: 10),
                                    Text('Tailor'),
                                  ],
                                ),
                              ),
                            ],
                            onChanged: (value) {
                              if (value != null) {
                                setState(() => userType = value);
                              }
                            },
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: TextField(
                          controller: nameController,
                          decoration: inputDecoration('Name', Icons.person),
                          textInputAction: TextInputAction.next,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: TextField(
                          controller: emailController,
                          decoration: inputDecoration('Email', Icons.email),
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: TextField(
                          controller: passwordController,
                          obscureText: true,
                          decoration: inputDecoration('Password', Icons.lock),
                          textInputAction: TextInputAction.done,
                          onSubmitted: (_) => isLoading ? null : signUp(),
                        ),
                      ),
                      const SizedBox(height: 30),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.blue,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(30),
                            ),
                          ),
                          onPressed: isLoading ? null : signUp,
                          child: Text(
                            "Sign Up as $userType",
                            style: const TextStyle(
                              fontSize: 16,
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 15),
                      SizedBox(
                        width: double.infinity,
                        height: 55,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(30),
                            ),
                          ),
                          onPressed: isLoading ? null : signUpWithGoogle,
                          icon: Image.asset(
                            'assets/icons/google.png',
                            height: 25,
                          ),
                          label: Text(
                            "Sign Up with Google as $userType",
                            style: const TextStyle(
                              fontSize: 13,
                              color: Colors.black87,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 15),
                      TextButton(
                        onPressed: () {
                          Navigator.pushReplacementNamed(context, '/login');
                        },
                        child: const Text(
                          "Already have an account? Login",
                          style: TextStyle(color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (isLoading)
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
