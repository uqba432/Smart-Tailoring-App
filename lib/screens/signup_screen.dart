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
  // Luxury theme colors
  static const Color midnight = Color(0xFF111827);
  static const Color gold = Color(0xFFC6A56B);
  static const Color ivory = Color(0xFFF5F1E8);
  static const Color olive = Color(0xFF26352F);
  static const Color muted = Color(0xFF9CA3AF);

  final TextEditingController nameController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();

  final _formKey = GlobalKey<FormState>();

  String userType = 'Customer';
  bool isLoading = false;
  bool obscurePassword = true;

  final _emailValidator =
      ValidationBuilder().email().add((value) {
        if (value == null || value.isEmpty) return null;

        final parts = value.split('@');

        if (parts.length != 2) {
          return 'Invalid email format.';
        }

        final domain = parts[1].toLowerCase();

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
        };

        if (!allowedDomains.contains(domain)) {
          return 'Please use a valid email provider.';
        }

        return null;
      }).build();

  @override
  void initState() {
    super.initState();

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

  // EMAIL SIGNUP
  Future<void> signUp() async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) {
      return;
    }

    final name = nameController.text.trim();
    final email = emailController.text.trim();
    final password = passwordController.text;

    setState(() => isLoading = true);

    try {
      final userCredential = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(email: email, password: password);

      final User? user = userCredential.user;

      if (user == null) {
        _showError('Signup failed. User not created.');
        return;
      }

      await user.sendEmailVerification();

      await user.updateDisplayName('$name - $userType');

      await FirebaseFirestore.instance
          .collection('${userType.toLowerCase()}s')
          .doc(user.uid)
          .set({
            'uid': user.uid,
            'name': name,
            'email': email,
            'userType': userType,
            'createdAt': Timestamp.now(),
            'emailVerified': user.emailVerified,
          });

      // Sign out until email is verified
      await FirebaseAuth.instance.signOut();

      if (!mounted) return;

      _showSuccess(
        'A verification link has been sent to $email. '
        'Please verify your email to continue.',
        onDismiss: () {
          if (!mounted) return;
          Navigator.pushReplacementNamed(context, '/login');
        },
      );
    } on FirebaseAuthException catch (e) {
      String message = 'Signup failed. Please try again.';

      if (e.code == 'weak-password') {
        message = 'The password provided is too weak.';
      } else if (e.code == 'email-already-in-use') {
        message = 'An account already exists with this email.';
      } else if (e.code == 'invalid-email') {
        message = 'The email address is not valid.';
      }

      _showError(message);
    } catch (e) {
      _showError('Signup failed due to an unexpected error. Please try again.');
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  // GOOGLE SIGNUP
  Future<void> signUpWithGoogle() async {
    if (isLoading) return;

    setState(() => isLoading = true);

    try {
      UserCredential userCredential;

      if (kIsWeb) {
        final provider = GoogleAuthProvider();
        provider.setCustomParameters({'prompt': 'select_account'});

        userCredential = await FirebaseAuth.instance.signInWithPopup(provider);
      } else {
        final GoogleSignInAccount? googleUser = await GoogleSignIn().signIn();

        if (googleUser == null) return;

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
        _showError('Google signup failed. User not created.');
        return;
      }

      final uid = user.uid;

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
            'You already have an account as a $userType. Please login instead.',
          );
        } else {
          _showError(
            'You already have an account as a $existingUserType. '
            'Please login or use a different Google account.',
          );
        }

        await FirebaseAuth.instance.signOut();

        if (!kIsWeb) {
          await GoogleSignIn().signOut();
        }

        return;
      }

      final userCollection = FirebaseFirestore.instance.collection(
        '${userType.toLowerCase()}s',
      );

      final displayName = user.displayName ?? nameController.text.trim();

      await userCollection.doc(uid).set({
        'uid': uid,
        'name': displayName,
        'email': user.email,
        'userType': userType,
        'createdAt': Timestamp.now(),
        'emailVerified': user.emailVerified,
      });

      final nameToSet = displayName.isNotEmpty ? displayName : 'User';

      await user.updateDisplayName('$nameToSet - $userType');

      _navigateToDashboard();
    } on FirebaseAuthException catch (e) {
      if (e.code == 'popup-closed-by-user' ||
          e.code == 'cancelled-popup-request') {
        return;
      }

      if (e.code == 'account-exists-with-different-credential') {
        _showError('This email is already in use with another sign-in method.');
      } else if (e.code == 'popup-blocked') {
        _showError('Popup was blocked. Please allow popups and try again.');
      } else if (e.code == 'unauthorized-domain') {
        _showError('This website domain is not authorized in Firebase.');
      } else {
        _showError('Google signup failed: ${e.message}');
      }
    } catch (e) {
      _showError('Google signup failed. Please try again.');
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

  void _showError(String message) {
    if (!mounted) return;

    showDialog(
      context: context,
      builder:
          (dialogContext) => AlertDialog(
            backgroundColor: ivory,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: const Text(
              'Something went wrong',
              style: TextStyle(color: midnight, fontWeight: FontWeight.bold),
            ),
            content: Text(message, style: const TextStyle(color: midnight)),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text(
                  'OK',
                  style: TextStyle(color: olive, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
    );
  }

  void _showSuccess(String message, {VoidCallback? onDismiss}) {
    if (!mounted) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder:
          (dialogContext) => AlertDialog(
            backgroundColor: ivory,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: const Row(
              children: [
                Icon(Icons.check_circle, color: olive),
                SizedBox(width: 10),
                Text(
                  'Account Created',
                  style: TextStyle(
                    color: midnight,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            content: Text(message, style: const TextStyle(color: midnight)),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(dialogContext);
                  onDismiss?.call();
                },
                child: const Text(
                  'CONTINUE',
                  style: TextStyle(color: olive, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
    );
  }

  // INPUT FIELD
  Widget _buildInput({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    required String? Function(String?) validator,
    TextInputType keyboardType = TextInputType.text,
    TextInputAction action = TextInputAction.next,
    bool isPassword = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: midnight,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 9),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          textInputAction: action,
          obscureText: isPassword && obscurePassword,
          validator: validator,
          style: const TextStyle(color: midnight, fontSize: 14),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: muted, fontSize: 13),
            prefixIcon: Icon(icon, color: gold, size: 20),
            suffixIcon:
                isPassword
                    ? IconButton(
                      onPressed: () {
                        setState(() {
                          obscurePassword = !obscurePassword;
                        });
                      },
                      icon: Icon(
                        obscurePassword
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        color: muted,
                        size: 20,
                      ),
                    )
                    : null,
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 17,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Color(0xFFE5E0D5)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Color(0xFFE5E0D5)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: gold, width: 1.5),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Colors.redAccent),
            ),
          ),
        ),
      ],
    );
  }

  // CUSTOMER / TAILOR SELECTOR
  Widget _buildRoleSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'I WANT TO JOIN AS',
          style: TextStyle(
            color: midnight,
            fontWeight: FontWeight.w800,
            fontSize: 12,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _roleCard(
                title: 'Customer',
                subtitle: 'Find a tailor',
                icon: Icons.person_outline_rounded,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _roleCard(
                title: 'Tailor',
                subtitle: 'Offer services',
                icon: Icons.content_cut_rounded,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _roleCard({
    required String title,
    required String subtitle,
    required IconData icon,
  }) {
    final selected = userType == title;

    return InkWell(
      onTap:
          isLoading
              ? null
              : () {
                setState(() => userType = title);
              },
      borderRadius: BorderRadius.circular(15),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 10),
        decoration: BoxDecoration(
          color: selected ? olive : Colors.white,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(
            color: selected ? gold : const Color(0xFFE5E0D5),
            width: selected ? 1.6 : 1,
          ),
        ),
        child: Column(
          children: [
            Icon(icon, color: selected ? gold : muted, size: 27),
            const SizedBox(height: 8),
            Text(
              title,
              style: TextStyle(
                color: selected ? ivory : midnight,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: selected ? ivory.withOpacity(0.7) : muted,
                fontSize: 11,
              ),
            ),
            if (selected) ...[
              const SizedBox(height: 8),
              const Icon(Icons.check_circle, color: gold, size: 17),
            ],
          ],
        ),
      ),
    );
  }

  // MAIN UI
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: midnight,
      body: Stack(
        children: [
          // Full page scroll
          Positioned.fill(
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 25),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: 15),

                      // HEADER
                      Column(
                        children: [
                          Container(
                            height: 76,
                            width: 76,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: gold.withOpacity(0.12),
                              border: Border.all(
                                color: gold.withOpacity(0.6),
                                width: 1.3,
                              ),
                            ),
                            child: const Icon(
                              Icons.content_cut_rounded,
                              color: gold,
                              size: 36,
                            ),
                          ),
                          const SizedBox(height: 17),
                          const Text(
                            'SMART TAILORING',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: ivory,
                              fontSize: 23,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 2.5,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'CREATE YOUR ACCOUNT',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: gold,
                              fontSize: 11,
                              letterSpacing: 2,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Your perfect style journey starts here.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: ivory.withOpacity(0.65),
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 30),

                      // SIGNUP CARD
                      Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: ivory,
                          borderRadius: BorderRadius.circular(25),
                          border: Border.all(
                            color: gold.withOpacity(0.45),
                            width: 1,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.2),
                              blurRadius: 25,
                              offset: const Offset(0, 12),
                            ),
                          ],
                        ),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const Text(
                                'Create Account',
                                style: TextStyle(
                                  color: midnight,
                                  fontSize: 25,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              const SizedBox(height: 7),
                              const Text(
                                'Enter your details to get started.',
                                style: TextStyle(color: muted, fontSize: 13),
                              ),

                              const SizedBox(height: 25),

                              _buildRoleSelector(),

                              const SizedBox(height: 24),

                              _buildInput(
                                controller: nameController,
                                label: 'FULL NAME',
                                hint: 'Enter your full name',
                                icon: Icons.person_outline,
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty) {
                                    return 'Please enter your name.';
                                  }
                                  return null;
                                },
                              ),

                              const SizedBox(height: 19),

                              _buildInput(
                                controller: emailController,
                                label: 'EMAIL ADDRESS',
                                hint: 'example@gmail.com',
                                icon: Icons.email_outlined,
                                keyboardType: TextInputType.emailAddress,
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty) {
                                    return 'Please enter your email.';
                                  }
                                  return _emailValidator(value.trim());
                                },
                              ),

                              const SizedBox(height: 19),

                              _buildInput(
                                controller: passwordController,
                                label: 'PASSWORD',
                                hint: 'Create a secure password',
                                icon: Icons.lock_outline,
                                isPassword: true,
                                action: TextInputAction.done,
                                validator: (value) {
                                  if (value == null || value.isEmpty) {
                                    return 'Please enter a password.';
                                  }
                                  if (value.length < 6) {
                                    return 'Password must be at least 6 characters.';
                                  }
                                  return null;
                                },
                              ),

                              const SizedBox(height: 25),

                              // EMAIL SIGNUP BUTTON
                              SizedBox(
                                height: 54,
                                child: ElevatedButton(
                                  onPressed: isLoading ? null : signUp,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: olive,
                                    foregroundColor: ivory,
                                    disabledBackgroundColor: olive.withOpacity(
                                      0.5,
                                    ),
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Icon(
                                        Icons.person_add_alt_1,
                                        size: 19,
                                      ),
                                      const SizedBox(width: 10),
                                      Text(
                                        'CREATE $userType ACCOUNT',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          letterSpacing: 1,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),

                              const SizedBox(height: 20),

                              // DIVIDER
                              Row(
                                children: [
                                  Expanded(
                                    child: Divider(
                                      color: muted.withOpacity(0.4),
                                    ),
                                  ),
                                  const Padding(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 12,
                                    ),
                                    child: Text(
                                      'OR CONTINUE WITH',
                                      style: TextStyle(
                                        color: muted,
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        letterSpacing: 1,
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    child: Divider(
                                      color: muted.withOpacity(0.4),
                                    ),
                                  ),
                                ],
                              ),

                              const SizedBox(height: 18),

                              // GOOGLE SIGNUP
                              SizedBox(
                                height: 52,
                                child: OutlinedButton(
                                  onPressed:
                                      isLoading ? null : signUpWithGoogle,
                                  style: OutlinedButton.styleFrom(
                                    backgroundColor: Colors.white,
                                    foregroundColor: midnight,
                                    side: const BorderSide(
                                      color: Color(0xFFE5E0D5),
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Image.asset(
                                        'assets/icons/google.png',
                                        height: 21,
                                        width: 21,
                                        errorBuilder: (context, error, stack) {
                                          return const Icon(
                                            Icons.g_mobiledata,
                                            size: 27,
                                            color: Colors.blue,
                                          );
                                        },
                                      ),
                                      const SizedBox(width: 10),
                                      Flexible(
                                        child: Text(
                                          'Sign up with Google',
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: midnight,
                                            fontWeight: FontWeight.w700,
                                            fontSize: 13,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),

                              const SizedBox(height: 23),

                              // LOGIN LINK
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Flexible(
                                    child: Text(
                                      'Already have an account?',
                                      style: TextStyle(
                                        color: muted,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                  TextButton(
                                    onPressed:
                                        isLoading
                                            ? null
                                            : () {
                                              Navigator.pushReplacementNamed(
                                                context,
                                                '/login',
                                              );
                                            },
                                    child: const Text(
                                      'Login',
                                      style: TextStyle(
                                        color: olive,
                                        fontWeight: FontWeight.w900,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 25),

                      // FOOTER
                      Text(
                        'SMART TAILORING  •  STYLE WITH CONFIDENCE',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: ivory.withOpacity(0.45),
                          fontSize: 9,
                          letterSpacing: 1.2,
                          fontWeight: FontWeight.w600,
                        ),
                      ),

                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // LOADING OVERLAY
          if (isLoading)
            Positioned.fill(
              child: Container(
                color: Colors.black.withOpacity(0.55),
                child: const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircularProgressIndicator(color: gold, strokeWidth: 3),
                      SizedBox(height: 18),
                      Text(
                        'PLEASE WAIT...',
                        style: TextStyle(
                          color: ivory,
                          fontSize: 12,
                          letterSpacing: 2,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
