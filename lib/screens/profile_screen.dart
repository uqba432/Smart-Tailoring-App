import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

// StatefulWidget used to handle asynchronous data loading (name and email)
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  _ProfileScreenState createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  // Variables to store name and email of logged-in user
  String? name;
  String? email;
  bool isLoading = true; // Show loading spinner until data is fetched

  @override
  void initState() {
    super.initState();
    _loadUserProfile(); // Fetch user data when the screen loads
  }

  // Fetch the logged-in user's profile data from Firestore
  Future<void> _loadUserProfile() async {
    User? user = FirebaseAuth.instance.currentUser;

    if (user != null) {
      // Get data from 'customers' collection using user's UID
      DocumentSnapshot<Map<String, dynamic>> doc =
          await FirebaseFirestore.instance
              .collection(
                'customers',
              ) // Replace with 'tailors' for tailor dashboard
              .doc(user.uid)
              .get();

      if (doc.exists) {
        // If user document exists, extract name and email
        setState(() {
          name = doc.data()?['name'] ?? 'No name found';
          email = doc.data()?['email'] ?? 'No email found';
          isLoading = false;
        });
      } else {
        // Document does not exist
        setState(() {
          name = 'No user data found';
          email = '';
          isLoading = false;
        });
      }
    } else {
      // No logged-in user found
      setState(() {
        name = 'No logged in user';
        email = '';
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white, // Set background color to white
      appBar: AppBar(
        backgroundColor: Colors.cyan, // AppBar color set to cyan
        title: Text("My Profile", style: TextStyle(color: Colors.black)),
        iconTheme: IconThemeData(color: Colors.black), // Back button color
        elevation: 1,
      ),
      body:
          isLoading
              // Show loading indicator while fetching data
              ? Center(child: CircularProgressIndicator())
              : SingleChildScrollView(
                child: Container(
                  padding: EdgeInsets.all(24.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      // Profile avatar icon
                      CircleAvatar(
                        radius: 60,
                        backgroundColor: Colors.cyan,
                        child: Icon(
                          Icons.person,
                          size: 70,
                          color: Colors.white,
                        ),
                      ),
                      SizedBox(height: 24),

                      // Show user's name
                      _buildProfileInfo(label: "Name", value: name ?? ''),
                      SizedBox(height: 12),

                      // Show user's email
                      _buildProfileInfo(label: "Email", value: email ?? ''),
                      SizedBox(height: 12),

                      // Logout button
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
                        onPressed: () async {
                          await FirebaseAuth.instance
                              .signOut(); // Sign out user
                          Navigator.pushReplacementNamed(
                            context,
                            '/login',
                          ); // Go back to login screen
                        },
                      ),
                    ],
                  ),
                ),
              ),
    );
  }

  // Reusable widget to build info blocks (Name, Email, etc.)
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
