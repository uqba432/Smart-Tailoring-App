import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  // Luxury Theme Colors
  static const Color backgroundColor = Color(0xFF111827);
  static const Color cardColor = Color(0xFF1F2937);
  static const Color goldColor = Color(0xFFC6A56B);
  static const Color ivoryColor = Color(0xFFF5F1E8);

  String? name;
  String? email;

  bool isLoading = true;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    _loadUserProfile();
  }

  // Load User Profile From Firestore
  Future<void> _loadUserProfile() async {
    try {
      User? user = FirebaseAuth.instance.currentUser;

      if (user != null) {
        DocumentSnapshot<Map<String, dynamic>> doc =
            await FirebaseFirestore.instance
                .collection('customers')
                .doc(user.uid)
                .get();

        if (!mounted) return;

        if (doc.exists) {
          setState(() {
            name = doc.data()?['name'] ?? 'No name found';
            email = doc.data()?['email'] ?? 'No email found';
            isLoading = false;
          });
        } else {
          setState(() {
            name = 'No user data found';
            email = '';
            isLoading = false;
          });
        }
      } else {
        if (!mounted) return;

        setState(() {
          name = 'No logged in user';
          email = '';
          isLoading = false;
        });
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        errorMessage = 'Unable to load profile. Please try again.';
        isLoading = false;
      });
    }
  }

  // Logout Function
  Future<void> _logout() async {
    await FirebaseAuth.instance.signOut();

    if (!mounted) return;

    Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,

      // App Bar
      appBar: AppBar(
        backgroundColor: backgroundColor,
        elevation: 0,
        centerTitle: true,
        iconTheme: const IconThemeData(color: goldColor),
        title: const Text(
          "My Profile",
          style: TextStyle(
            color: ivoryColor,
            fontSize: 21,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),

      // Profile Body
      body: SafeArea(
        child:
            isLoading
                ? const Center(
                  child: CircularProgressIndicator(color: goldColor),
                )
                : errorMessage != null
                ? _buildError()
                : LayoutBuilder(
                  builder: (context, constraints) {
                    return SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.all(20),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 550),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              const SizedBox(height: 15),

                              // Profile Header Card
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 30,
                                  horizontal: 20,
                                ),
                                decoration: BoxDecoration(
                                  color: cardColor,
                                  borderRadius: BorderRadius.circular(24),
                                  border: Border.all(
                                    color: goldColor.withOpacity(0.4),
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.20),
                                      blurRadius: 15,
                                      offset: const Offset(0, 6),
                                    ),
                                  ],
                                ),
                                child: Column(
                                  children: [
                                    // Profile Avatar
                                    Container(
                                      padding: const EdgeInsets.all(5),
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: goldColor,
                                          width: 2,
                                        ),
                                      ),
                                      child: const CircleAvatar(
                                        radius: 58,
                                        backgroundColor: Color(0xFF293548),
                                        child: Icon(
                                          Icons.person_outline,
                                          size: 65,
                                          color: goldColor,
                                        ),
                                      ),
                                    ),

                                    const SizedBox(height: 20),

                                    Text(
                                      name ?? 'No Name',
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        color: ivoryColor,
                                        fontSize: 23,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),

                                    const SizedBox(height: 8),

                                    const Text(
                                      "CUSTOMER PROFILE",
                                      style: TextStyle(
                                        color: goldColor,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        letterSpacing: 2,
                                      ),
                                    ),

                                    const SizedBox(height: 18),

                                    Container(
                                      height: 2,
                                      width: 55,
                                      decoration: BoxDecoration(
                                        color: goldColor,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              const SizedBox(height: 30),

                              // Section Heading
                              const Align(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  "Personal Information",
                                  style: TextStyle(
                                    color: ivoryColor,
                                    fontSize: 19,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),

                              const SizedBox(height: 18),

                              // Name Information
                              _buildProfileInfo(
                                icon: Icons.person_outline,
                                label: "Full Name",
                                value: name ?? '',
                              ),

                              const SizedBox(height: 16),

                              // Email Information
                              _buildProfileInfo(
                                icon: Icons.email_outlined,
                                label: "Email Address",
                                value: email ?? '',
                              ),

                              const SizedBox(height: 35),

                              // Logout Button
                              SizedBox(
                                width: double.infinity,
                                height: 55,
                                child: ElevatedButton.icon(
                                  onPressed: _logout,
                                  icon: const Icon(
                                    Icons.logout,
                                    color: Colors.white,
                                  ),
                                  label: const Text(
                                    "Logout",
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF9B4545),
                                    elevation: 4,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(15),
                                    ),
                                  ),
                                ),
                              ),

                              const SizedBox(height: 25),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
      ),
    );
  }

  // Error Widget
  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(25),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, color: goldColor, size: 55),
            const SizedBox(height: 15),
            Text(
              errorMessage ?? 'Something went wrong.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: ivoryColor, fontSize: 15),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () {
                setState(() {
                  isLoading = true;
                  errorMessage = null;
                });
                _loadUserProfile();
              },
              style: ElevatedButton.styleFrom(backgroundColor: goldColor),
              child: const Text(
                "Try Again",
                style: TextStyle(color: backgroundColor),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Reusable Profile Information Card
  Widget _buildProfileInfo({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: goldColor.withOpacity(0.30)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.15),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          // Information Icon
          Container(
            height: 45,
            width: 45,
            decoration: BoxDecoration(
              color: goldColor.withOpacity(0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: goldColor, size: 24),
          ),

          const SizedBox(width: 15),

          // Information Text
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: goldColor,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),

                const SizedBox(height: 6),

                Text(
                  value,
                  style: const TextStyle(
                    color: ivoryColor,
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                  ),
                  softWrap: true,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
