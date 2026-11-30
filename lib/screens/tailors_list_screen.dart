import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart'; // Firestore package for database

// Stateless widget for Tailors List screen
class TailorsListScreen extends StatelessWidget {
  const TailorsListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // App bar with title and optional icon
      appBar: AppBar(
        backgroundColor: Colors.cyan,
        title: Text("Tailors List"),
        actions: [
          IconButton(
            icon: Image.asset(
              'assets/icons/tailor_list.png',
              width: 24,
              height: 24,
              errorBuilder: (context, error, stackTrace) {
                return Icon(Icons.error); // Shows error icon if asset fails
              },
            ),
            onPressed: () {
              // define action when icon is pressed
            },
          ),
        ],
      ),

      // Body that listens to real-time Firestore data
      body: Container(
        color: Colors.white,
        child: StreamBuilder(
          // Listening to the 'tailors' collection in Firestore
          stream: FirebaseFirestore.instance.collection('tailors').snapshots(),
          builder: (context, snapshot) {
            // Show loading spinner while waiting for data
            if (snapshot.connectionState == ConnectionState.waiting) {
              return Center(child: CircularProgressIndicator());
            }

            // If no data or empty list, show message
            if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
              return Center(child: Text("No tailors found."));
            }

            // Extract documents (tailor records)
            final tailorDocs = snapshot.data!.docs;

            // Build a scrollable list of tailor tiles
            return ListView.builder(
              itemCount: tailorDocs.length,
              itemBuilder: (context, index) {
                final tailor = tailorDocs[index];

                // Retrieve data fields from Firestore
                final name = tailor['name'] ?? 'No Name';
                final email = tailor['email'] ?? 'No Email';

                // Display tailor tile with sample rating (can be dynamic later)
                return _buildTailorTile(name, email, 4);
              },
            );
          },
        ),
      ),
    );
  }

  // Widget to create each tailor tile/card
  Widget _buildTailorTile(String name, String details, int rating) {
    return Card(
      margin: EdgeInsets.symmetric(vertical: 8, horizontal: 16),
      color: Colors.cyan, // Card color
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        // Tailor name as title
        title: Text(
          name,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),

        // Tailor description (currently using email) and rating
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              details, // Typically email or additional info
              style: TextStyle(fontSize: 14, color: Colors.white),
            ),
            SizedBox(height: 4),
            _buildRating(rating), // Call star rating method
          ],
        ),

        // Icon for tailor
        leading: Image.asset(
          'assets/icons/tailor_list.png',
          width: 40,
          height: 40,
          errorBuilder: (context, error, stackTrace) {
            return Icon(Icons.error); // Fallback if image fails to load
          },
        ),

        // Removed trailing arrow icon here
        // trailing: Icon(Icons.arrow_forward_ios, size: 16, color: Colors.white),
        onTap: () {
          // Optional: Handle what happens when a tailor is tapped
        },
      ),
    );
  }

  // Method to show star rating using yellow stars
  Widget _buildRating(int rating) {
    return Row(
      children: List.generate(5, (index) {
        return Icon(
          Icons.star,
          size: 16,
          color: index < rating ? Colors.yellow : Colors.white30,
        );
      }),
    );
  }
}
