import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class TailorsListScreen extends StatelessWidget {
  const TailorsListScreen({super.key});

  // Luxury Theme Colors
  static const Color backgroundColor = Color(0xFF111827);
  static const Color cardColor = Color(0xFF1F2937);
  static const Color goldColor = Color(0xFFC6A56B);
  static const Color ivoryColor = Color(0xFFF5F1E8);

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
          "Tailors List",
          style: TextStyle(
            color: ivoryColor,
            fontSize: 21,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Image.asset(
              'assets/icons/tailor_list.png',
              width: 28,
              height: 28,
              errorBuilder: (context, error, stackTrace) {
                return const Icon(Icons.content_cut, color: goldColor);
              },
            ),
          ),
        ],
      ),

      // Firestore Data
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance.collection('tailors').snapshots(),

        builder: (context, snapshot) {
          // Loading
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: goldColor),
            );
          }

          // Error
          if (snapshot.hasError) {
            return const Center(
              child: Text(
                "Unable to load tailors. Please try again.",
                style: TextStyle(color: ivoryColor, fontSize: 15),
                textAlign: TextAlign.center,
              ),
            );
          }

          // Empty Data
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.people_outline, color: goldColor, size: 65),
                  SizedBox(height: 15),
                  Text(
                    "No Tailors Found",
                    style: TextStyle(
                      color: ivoryColor,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    "Please check back later.",
                    style: TextStyle(color: Colors.white60, fontSize: 14),
                  ),
                ],
              ),
            );
          }

          final tailorDocs = snapshot.data!.docs;

          // Tailors List
          return ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
            itemCount: tailorDocs.length,

            itemBuilder: (context, index) {
              final tailor = tailorDocs[index];

              final data = tailor.data();

              final name = data['name']?.toString() ?? 'No Name';
              final email = data['email']?.toString() ?? 'No Email';

              return _buildTailorTile(name, email);
            },
          );
        },
      ),
    );
  }

  // Luxury Tailor Card
  Widget _buildTailorTile(String name, String email) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),

      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: goldColor.withOpacity(0.35), width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.20),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),

      child: Padding(
        padding: const EdgeInsets.all(16),

        child: Row(
          children: [
            // Tailor Icon
            Container(
              height: 65,
              width: 65,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: goldColor.withOpacity(0.12),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: goldColor.withOpacity(0.4)),
              ),

              child: Image.asset(
                'assets/icons/tailor_list.png',
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) {
                  return const Icon(
                    Icons.content_cut,
                    color: goldColor,
                    size: 35,
                  );
                },
              ),
            ),

            const SizedBox(width: 16),

            // Tailor Information
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: ivoryColor,
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 8),

                  Row(
                    children: [
                      const Icon(
                        Icons.email_outlined,
                        color: goldColor,
                        size: 17,
                      ),

                      const SizedBox(width: 7),

                      Expanded(
                        child: Text(
                          email,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white60,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 10),

                  Container(
                    height: 2,
                    width: 40,
                    decoration: BoxDecoration(
                      color: goldColor,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
