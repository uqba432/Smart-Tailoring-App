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
  final _formKey = GlobalKey<FormState>();

  bool _isLoading = false;
  bool _obscurePassword = true;

  static const Color midnight = Color(0xFF111827);
  static const Color gold = Color(0xFFC6A56B);
  static const Color ivory = Color(0xFFF5F1E8);
  static const Color olive = Color(0xFF26352F);

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  void _showError(String message, {List<Widget>? actions}) {
    if (!mounted) return;

    showDialog(
      context: context,
      builder:
          (dialogContext) => AlertDialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
            ),
            title: const Text(
              'Login unsuccessful',
              style: TextStyle(color: midnight, fontWeight: FontWeight.bold),
            ),
            content: Text(message),
            actions:
                actions ??
                [
                  TextButton(
                    onPressed: () => Navigator.pop(dialogContext),
                    child: const Text('OK'),
                  ),
                ],
          ),
    );
  }

  void _showSuccess(String message) {
    if (!mounted) return;

    showDialog(
      context: context,
      builder:
          (dialogContext) => AlertDialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
            ),
            title: const Text(
              'Success',
              style: TextStyle(color: midnight, fontWeight: FontWeight.bold),
            ),
            content: Text(message),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('OK'),
              ),
            ],
          ),
    );
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  String _authErrorMessage(FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Invalid email or password.';

      case 'invalid-email':
        return 'Please enter a valid email address.';

      case 'user-disabled':
        return 'This account has been disabled.';

      case 'too-many-requests':
        return 'Too many attempts. Please try again later.';

      case 'network-request-failed':
        return 'Internet connection problem.';

      case 'email-already-in-use':
        return 'This email address is already registered.';

      case 'weak-password':
        return 'Please use a stronger password.';

      default:
        return 'Something went wrong. Please try again.';
    }
  }

  Future<void> _resendVerificationEmail(User? user) async {
    if (user == null) {
      _showError('No user found.');
      return;
    }

    setState(() => _isLoading = true);

    try {
      await user.sendEmailVerification();
      _showSuccess('A new verification link has been sent to ${user.email}.');
    } catch (e) {
      debugPrint('Verification email error: $e');
      _showError('Could not send verification email. Try again later.');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<Map<String, dynamic>?> _getUserDocument(String uid) async {
    final customerDoc =
        await FirebaseFirestore.instance.collection('customers').doc(uid).get();

    if (customerDoc.exists) {
      return {'type': 'Customer', 'document': customerDoc};
    }

    final tailorDoc =
        await FirebaseFirestore.instance.collection('tailors').doc(uid).get();

    if (tailorDoc.exists) {
      return {'type': 'Tailor', 'document': tailorDoc};
    }

    return null;
  }

  void _navigateToDashboard(String userType) {
    if (!mounted) return;

    if (userType == 'Customer') {
      Navigator.pushNamedAndRemoveUntil(
        context,
        '/customer_dashboard',
        (route) => false,
      );
    } else if (userType == 'Tailor') {
      Navigator.pushNamedAndRemoveUntil(
        context,
        '/tailor_dashboard',
        (route) => false,
      );
    } else {
      _showError('Could not identify your account type.');
    }
  }

  Future<void> login() async {
    if (_isLoading) return;
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final credential = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: emailController.text.trim(),
        password: passwordController.text,
      );

      User? user = credential.user;

      if (user == null) {
        _showError('Login failed. User not found.');
        return;
      }

      await user.reload();
      user = FirebaseAuth.instance.currentUser;

      if (user == null) {
        _showError('Unable to load your account.');
        return;
      }

      if (!user.emailVerified) {
        _showError(
          'Your email address is not verified. Please check your inbox.',
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                _resendVerificationEmail(user);
              },
              child: const Text('Resend Email'),
            ),
            TextButton(
              onPressed: () async {
                Navigator.pop(context);
                await FirebaseAuth.instance.signOut();
              },
              child: const Text('Sign out'),
            ),
          ],
        );

        await FirebaseAuth.instance.signOut();
        return;
      }

      final result = await _getUserDocument(user.uid);

      String userType;

      if (result != null) {
        userType = result['type'] as String;

        final doc =
            result['document'] as DocumentSnapshot<Map<String, dynamic>>;

        final data = doc.data();

        if (data != null && data['emailVerified'] == false) {
          await doc.reference.update({'emailVerified': true});
        }
      } else {
        userType = 'Customer';

        await FirebaseFirestore.instance
            .collection('customers')
            .doc(user.uid)
            .set({
              'uid': user.uid,
              'name':
                  user.displayName ?? emailController.text.trim().split('@')[0],
              'email': user.email,
              'userType': userType,
              'createdAt': Timestamp.now(),
              'emailVerified': true,
            }, SetOptions(merge: true));
      }

      _navigateToDashboard(userType);
    } on FirebaseAuthException catch (e) {
      debugPrint('Login error: ${e.code}');
      _showError(_authErrorMessage(e));
    } catch (e) {
      debugPrint('Login error: $e');
      _showError(
        'Login could not be completed. Check your connection and try again.',
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> loginWithGoogle() async {
    if (_isLoading) return;

    setState(() => _isLoading = true);

    try {
      UserCredential userCredential;

      if (kIsWeb) {
        final provider = GoogleAuthProvider();
        provider.setCustomParameters({'prompt': 'select_account'});

        userCredential = await FirebaseAuth.instance.signInWithPopup(provider);
      } else {
        await GoogleSignIn().signOut();
        await FirebaseAuth.instance.signOut();

        final googleUser = await GoogleSignIn().signIn();

        if (googleUser == null) return;

        final googleAuth = await googleUser.authentication;

        final googleCredential = GoogleAuthProvider.credential(
          accessToken: googleAuth.accessToken,
          idToken: googleAuth.idToken,
        );

        userCredential = await FirebaseAuth.instance.signInWithCredential(
          googleCredential,
        );
      }

      final user = userCredential.user;

      if (user == null) {
        _showError('Google sign-in failed.');
        return;
      }

      if (!user.emailVerified) {
        _showError('Your Google email could not be verified.');
        await FirebaseAuth.instance.signOut();
        return;
      }

      final result = await _getUserDocument(user.uid);

      if (result == null) {
        final isNewAccount =
            userCredential.additionalUserInfo?.isNewUser ?? false;

        if (isNewAccount) {
          try {
            await user.delete();
          } catch (e) {
            debugPrint('Google account cleanup error: $e');
          }
        }

        await FirebaseAuth.instance.signOut();

        if (!kIsWeb) {
          try {
            await GoogleSignIn().signOut();
          } catch (_) {}
        }

        if (!mounted) return;

        _showMessage("You don't have an account yet. Please sign up first.");

        Navigator.pushReplacementNamed(context, '/signup');
        return;
      }

      final userType = result['type'] as String;

      final doc = result['document'] as DocumentSnapshot<Map<String, dynamic>>;

      final data = doc.data();

      if (data != null && data['emailVerified'] == false) {
        await doc.reference.update({'emailVerified': true});
      }

      _navigateToDashboard(userType);
    } on FirebaseAuthException catch (e) {
      if (e.code == 'popup-closed-by-user' ||
          e.code == 'cancelled-popup-request') {
        return;
      }

      debugPrint('Google login error: ${e.code}');

      String message = 'Google sign-in failed. Please try again.';

      if (e.code == 'account-exists-with-different-credential') {
        message = 'This email already has a different sign-in method.';
      } else if (e.code == 'popup-blocked') {
        message = 'Please allow popups in your browser.';
      } else if (e.code == 'unauthorized-domain') {
        message = 'This website domain is not authorized in Firebase.';
      }

      _showError(message);
    } catch (e) {
      debugPrint('Google sign-in error: $e');
      _showError('Google sign-in could not be completed.');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _forgotPassword() async {
    final email = emailController.text.trim();

    if (email.isEmpty ||
        !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      _showError('Please enter your email address first.');
      return;
    }

    setState(() => _isLoading = true);

    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);

      _showSuccess(
        'If this email is registered, a password reset link has been sent.',
      );
    } on FirebaseAuthException catch (e) {
      _showError(_authErrorMessage(e));
    } catch (e) {
      debugPrint('Password reset error: $e');
      _showError('Password reset could not be completed.');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Widget _buildInput({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    bool password = false,
    TextInputType keyboardType = TextInputType.text,
    TextInputAction action = TextInputAction.next,
    String? Function(String?)? validator,
    VoidCallback? onSubmitted,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: midnight,
            fontSize: 12,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.8,
          ),
        ),
        const SizedBox(height: 9),
        TextFormField(
          controller: controller,
          obscureText: password && _obscurePassword,
          keyboardType: keyboardType,
          textInputAction: action,
          validator: validator,
          onFieldSubmitted: (_) => onSubmitted?.call(),
          style: const TextStyle(color: midnight, fontSize: 14),
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: Icon(icon, color: olive, size: 20),
            suffixIcon:
                password
                    ? IconButton(
                      onPressed: () {
                        setState(() {
                          _obscurePassword = !_obscurePassword;
                        });
                      },
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        color: const Color(0xFF667085),
                      ),
                    )
                    : null,
            filled: true,
            fillColor: const Color(0xFFFCFBF8),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 18,
            ),
            hintStyle: const TextStyle(color: Color(0xFF98A2B3), fontSize: 13),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(15),
              borderSide: const BorderSide(color: Color(0xFFE4DED2)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(15),
              borderSide: const BorderSide(color: Color(0xFFE4DED2)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(15),
              borderSide: const BorderSide(color: gold, width: 1.6),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLoginCard() {
    return Card(
      color: Colors.white,
      elevation: 5,
      shadowColor: midnight.withOpacity(0.07),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(25),
        side: const BorderSide(color: Color(0xFFEAE4D8)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(25),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Sign In',
                style: TextStyle(
                  color: midnight,
                  fontSize: 27,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 7),
              const Text(
                'Enter your details to access your account.',
                style: TextStyle(
                  color: Color(0xFF667085),
                  fontSize: 13,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 27),

              _buildInput(
                controller: emailController,
                label: 'EMAIL ADDRESS',
                hint: 'Enter your email',
                icon: Icons.email_outlined,
                keyboardType: TextInputType.emailAddress,
                validator: (value) {
                  final email = value?.trim() ?? '';

                  if (email.isEmpty) return 'Email is required.';

                  if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
                    return 'Enter a valid email address.';
                  }

                  return null;
                },
              ),

              const SizedBox(height: 21),

              _buildInput(
                controller: passwordController,
                label: 'PASSWORD',
                hint: 'Enter your password',
                icon: Icons.lock_outline_rounded,
                password: true,
                action: TextInputAction.done,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Password is required.';
                  }
                  return null;
                },
                onSubmitted: login,
              ),

              const SizedBox(height: 8),

              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: _isLoading ? null : _forgotPassword,
                  child: const Text(
                    'Forgot Password?',
                    style: TextStyle(
                      color: olive,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 10),

              SizedBox(
                height: 55,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : login,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: gold,
                    foregroundColor: midnight,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'SIGN IN',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.3,
                        ),
                      ),
                      SizedBox(width: 10),
                      Icon(Icons.arrow_forward_rounded, size: 19),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 23),

              Row(
                children: [
                  Expanded(child: Divider(color: Colors.grey.shade300)),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 13),
                    child: Text(
                      'OR CONTINUE WITH',
                      style: TextStyle(
                        color: Color(0xFF98A2B3),
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1,
                      ),
                    ),
                  ),
                  Expanded(child: Divider(color: Colors.grey.shade300)),
                ],
              ),

              const SizedBox(height: 20),

              SizedBox(
                height: 53,
                child: OutlinedButton(
                  onPressed: _isLoading ? null : loginWithGoogle,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: midnight,
                    side: const BorderSide(color: Color(0xFFE4DED2)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Image.asset(
                        'assets/icons/google.png',
                        width: 21,
                        height: 21,
                        errorBuilder:
                            (_, __, ___) =>
                                const Icon(Icons.g_mobiledata, size: 28),
                      ),
                      const SizedBox(width: 12),
                      const Text(
                        'Continue with Google',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 25),

              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Flexible(
                    child: Text(
                      "Don't have an account? ",
                      style: TextStyle(color: Color(0xFF667085), fontSize: 12),
                    ),
                  ),
                  GestureDetector(
                    onTap:
                        _isLoading
                            ? null
                            : () {
                              Navigator.pushReplacementNamed(
                                context,
                                '/signup',
                              );
                            },
                    child: const Text(
                      'Sign Up',
                      style: TextStyle(
                        color: olive,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ivory,
      body: Stack(
        children: [
          // ONE PAGE SCROLL: header + form + footer
          Positioned.fill(
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: Column(
                children: [
                  // Full-width header - ab yeh bhi scroll hoga
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(20, 45, 20, 42),
                    decoration: const BoxDecoration(
                      color: midnight,
                      borderRadius: BorderRadius.only(
                        bottomLeft: Radius.circular(42),
                        bottomRight: Radius.circular(42),
                      ),
                    ),
                    child: Column(
                      children: [
                        Container(
                          width: 68,
                          height: 68,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: const Color(0xFF1D2737),
                            border: Border.all(
                              color: gold.withOpacity(0.7),
                              width: 1.3,
                            ),
                          ),
                          child: const Icon(
                            Icons.content_cut_rounded,
                            color: gold,
                            size: 33,
                          ),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'SMART TAILORING',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: ivory,
                            fontSize: 19,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 3,
                          ),
                        ),
                        const SizedBox(height: 9),
                        Container(width: 42, height: 1, color: gold),
                        const SizedBox(height: 13),
                        const Text(
                          'WELCOME BACK',
                          style: TextStyle(
                            color: gold,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 3,
                          ),
                        ),
                        const SizedBox(height: 9),
                        const Text(
                          'Your perfect fit awaits.',
                          style: TextStyle(
                            color: Color(0xFFB8C0CC),
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Login card - same page scroll ka hissa
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 28, 20, 20),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 460),
                        child: _buildLoginCard(),
                      ),
                    ),
                  ),

                  // Footer bhi page ke saath scroll hoga
                  const Padding(
                    padding: EdgeInsets.fromLTRB(20, 12, 20, 35),
                    child: Column(
                      children: [
                        Text(
                          'SMART TAILORING',
                          style: TextStyle(
                            color: midnight,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 2,
                          ),
                        ),
                        SizedBox(height: 7),
                        Text(
                          'CRAFTED WITH PRECISION  •  DESIGNED FOR YOU',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Color(0xFF98A2B3),
                            fontSize: 9,
                            letterSpacing: 1.1,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Loading overlay
          if (_isLoading)
            Positioned.fill(
              child: Container(
                color: midnight.withOpacity(0.55),
                child: const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircularProgressIndicator(color: gold, strokeWidth: 3),
                      SizedBox(height: 17),
                      Text(
                        'Please wait...',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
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
