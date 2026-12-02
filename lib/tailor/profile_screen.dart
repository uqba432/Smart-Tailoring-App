import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  static const Color midnight = Color(0xFF111827);
  static const Color champagne = Color(0xFFC6A56B);
  static const Color ivory = Color(0xFFF5F1E8);
  static const Color olive = Color(0xFF26352F);
  static const Color muted = Color(0xFF667085);

  User? get user => FirebaseAuth.instance.currentUser;

  Future<Map<String, dynamic>?> getTailorData() async {
    if (user == null) return null;

    final doc =
        await FirebaseFirestore.instance
            .collection('tailors')
            .doc(user!.uid)
            .get();

    if (doc.exists) {
      return doc.data();
    }

    return null;
  }

  // BACK TO TAILOR DASHBOARD
  void _goBack(BuildContext context) {
    final navigator = Navigator.of(context);

    if (navigator.canPop()) {
      navigator.pop();
    } else {
      navigator.pushNamedAndRemoveUntil('/tailor_dashboard', (route) => false);
    }
  }

  // LOGOUT
  Future<void> _logout(BuildContext context) async {
    try {
      await FirebaseAuth.instance.signOut();

      if (!context.mounted) return;

      Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Logout failed: $e'),
          backgroundColor: Colors.red.shade700,
        ),
      );
    }
  }

  // LOGOUT CONFIRMATION
  void _showLogoutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text(
            'Logout',
            style: TextStyle(color: midnight, fontWeight: FontWeight.bold),
          ),
          content: const Text(
            'Are you sure you want to logout from your account?',
            style: TextStyle(color: muted, height: 1.5),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text('Cancel', style: TextStyle(color: muted)),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                _logout(context);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: midnight,
                foregroundColor: champagne,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: const Text('Logout'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ivory,

      // APP BAR WITH BACK BUTTON
      appBar: AppBar(
        backgroundColor: midnight,
        elevation: 0,
        automaticallyImplyLeading: false,
        leading: IconButton(
          tooltip: 'Back to Dashboard',
          onPressed: () => _goBack(context),
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: champagne),
        ),
        title: const Text(
          'My Profile',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 19,
          ),
        ),
      ),

      body: SafeArea(
        child: FutureBuilder<Map<String, dynamic>?>(
          future: getTailorData(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return _buildLoading();
            }

            if (snapshot.hasError) {
              return _buildError(
                'Unable to load profile information: ${snapshot.error}',
              );
            }

            if (!snapshot.hasData || snapshot.data == null) {
              return _buildError('Profile information not found.');
            }

            final data = snapshot.data!;
            final name = data['name']?.toString() ?? 'No name';
            final email = data['email']?.toString() ?? 'No email';

            return SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(18),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 650),
                  child: Column(
                    children: [
                      _buildProfileHeader(name),
                      const SizedBox(height: 22),
                      _buildProfileCard(name, email),
                      const SizedBox(height: 22),
                      _buildAccountCard(),
                      const SizedBox(height: 22),
                      _buildLogoutButton(context),
                      const SizedBox(height: 28),
                      _buildFooter(),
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

  // LOADING
  Widget _buildLoading() {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(color: champagne, strokeWidth: 3),
          SizedBox(height: 18),
          Text(
            'Loading your profile...',
            style: TextStyle(color: muted, fontSize: 14),
          ),
        ],
      ),
    );
  }

  // ERROR / EMPTY STATE
  Widget _buildError(String message) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(25),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 85,
              height: 85,
              decoration: BoxDecoration(
                color: champagne.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.person_off_outlined,
                color: olive,
                size: 42,
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Profile Unavailable',
              style: TextStyle(
                color: midnight,
                fontSize: 19,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: muted, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }

  // PROFILE HEADER
  Widget _buildProfileHeader(String name) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(25),
      decoration: BoxDecoration(
        color: midnight,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: champagne.withValues(alpha: 0.65)),
        boxShadow: [
          BoxShadow(
            color: midnight.withValues(alpha: 0.12),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          const Text(
            'SMART TAILORING',
            style: TextStyle(
              color: champagne,
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 2.5,
            ),
          ),
          const SizedBox(height: 22),
          Container(
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: champagne, width: 2),
            ),
            child: CircleAvatar(
              radius: 49,
              backgroundColor: champagne.withValues(alpha: 0.16),
              child: const Icon(
                Icons.person_rounded,
                size: 57,
                color: champagne,
              ),
            ),
          ),
          const SizedBox(height: 17),
          Text(
            name,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 7),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: champagne.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: champagne.withValues(alpha: 0.5)),
            ),
            child: const Text(
              'TAILOR ACCOUNT',
              style: TextStyle(
                color: champagne,
                fontSize: 10,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.3,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // PROFILE INFORMATION CARD
  Widget _buildProfileCard(String name, String email) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(21),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFEAE4D8)),
        boxShadow: [
          BoxShadow(
            color: midnight.withValues(alpha: 0.05),
            blurRadius: 13,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.account_circle_outlined, color: champagne, size: 24),
              SizedBox(width: 10),
              Text(
                'Personal Information',
                style: TextStyle(
                  color: midnight,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 23),
          _buildInfoItem(
            label: 'FULL NAME',
            value: name,
            icon: Icons.person_outline_rounded,
          ),
          const SizedBox(height: 18),
          _buildInfoItem(
            label: 'EMAIL ADDRESS',
            value: email,
            icon: Icons.email_outlined,
          ),
        ],
      ),
    );
  }

  // INFORMATION ITEM
  Widget _buildInfoItem({
    required String label,
    required String value,
    required IconData icon,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: muted,
            fontSize: 10,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.1,
          ),
        ),
        const SizedBox(height: 9),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: ivory,
            borderRadius: BorderRadius.circular(13),
            border: Border.all(color: const Color(0xFFEAE4D8)),
          ),
          child: Row(
            children: [
              Icon(icon, color: champagne, size: 22),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  value,
                  style: const TextStyle(
                    color: midnight,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ACCOUNT CARD
  Widget _buildAccountCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(19),
      decoration: BoxDecoration(
        color: olive.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: olive.withValues(alpha: 0.14)),
      ),
      child: const Row(
        children: [
          Icon(Icons.verified_user_outlined, color: olive, size: 27),
          SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Account Information',
                  style: TextStyle(
                    color: midnight,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  'Your tailor profile information is securely stored.',
                  style: TextStyle(color: muted, fontSize: 11, height: 1.5),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // LOGOUT BUTTON
  Widget _buildLogoutButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 55,
      child: ElevatedButton.icon(
        onPressed: () => _showLogoutDialog(context),
        icon: const Icon(Icons.logout_rounded, color: champagne, size: 21),
        label: const Text(
          'LOGOUT FROM ACCOUNT',
          style: TextStyle(
            color: champagne,
            fontWeight: FontWeight.bold,
            fontSize: 13,
            letterSpacing: 0.7,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: midnight,
          elevation: 3,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
        ),
      ),
    );
  }

  // FOOTER
  Widget _buildFooter() {
    return const Column(
      children: [
        SizedBox(width: 45, child: Divider(color: champagne, thickness: 2)),
        SizedBox(height: 12),
        Text(
          'SMART TAILORING',
          style: TextStyle(
            color: muted,
            fontSize: 11,
            fontWeight: FontWeight.bold,
            letterSpacing: 2,
          ),
        ),
        SizedBox(height: 5),
        Text(
          'Premium Tailor Experience',
          style: TextStyle(color: muted, fontSize: 12),
        ),
      ],
    );
  }
}
