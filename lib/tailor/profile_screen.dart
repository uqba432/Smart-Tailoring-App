import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class ProfileScreen extends StatelessWidget {
  // Get the current logged-in user
  User? get user => FirebaseAuth.instance.currentUser;

  const ProfileScreen({super.key});

  // Fetch tailor data from Firestore
  Future<Map<String, dynamic>?> getTailorData() async {
    if (user == null) return null;

    // Reference the "tailors" collection
    final doc =
        await FirebaseFirestore.instance
            .collection('tailors')
            .doc(user!.uid)
            .get();

    if (doc.exists) {
      return doc.data();
    } else {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.cyan,
        title: Text("My Profile", style: TextStyle(color: Colors.black)),
        iconTheme: IconThemeData(color: Colors.black),
        elevation: 1,
      ),
      body: FutureBuilder<Map<String, dynamic>?>(
        future: getTailorData(),
        builder: (context, snapshot) {
          // Loading state
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator());
          }

          // Error or no data
          if (!snapshot.hasData || snapshot.data == null) {
            return Center(child: Text("Failed to load profile info."));
          }

          // Extract data
          final data = snapshot.data!;
          final name = data['name'] ?? 'No name';
          final email = data['email'] ?? 'No email';

          return SingleChildScrollView(
            child: Container(
              padding: EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  CircleAvatar(
                    radius: 60,
                    backgroundColor: Colors.cyan.shade700,
                    child: Icon(Icons.person, size: 70, color: Colors.white),
                  ),
                  SizedBox(height: 24),

                  // Name and Email Display
                  _buildProfileInfo(label: "Name", value: name),
                  SizedBox(height: 12),
                  _buildProfileInfo(label: "Email", value: email),
                  SizedBox(height: 24),

                  // Logout Button
                  ElevatedButton.icon(
                    icon: Icon(Icons.logout, color: Colors.white),
                    label: Text(
                      "Logout",
                      style: TextStyle(color: Colors.white),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.cyan.shade800,
                      padding: EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 12,
                      ),
                    ),
                    onPressed: () {
                      FirebaseAuth.instance.signOut();
                      Navigator.pushReplacementNamed(context, '/login');
                    },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // Reusable widget to show profile info
  Widget _buildProfileInfo({required String label, required String value}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "$label:",
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: Colors.cyan.shade800,
          ),
        ),
        SizedBox(height: 4),
        Container(
          width: double.infinity,
          padding: EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.cyan.shade200),
          ),
          child: Text(
            value,
            style: TextStyle(fontSize: 16, color: Colors.cyan.shade800),
          ),
        ),
      ],
    );
  }
}
