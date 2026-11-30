import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:firebase_auth/firebase_auth.dart';

import 'package:flutter/material.dart';

class IncomingOrdersScreen extends StatefulWidget {
  const IncomingOrdersScreen({super.key});

  @override
  _IncomingOrdersScreenState createState() => _IncomingOrdersScreenState();
}

class _IncomingOrdersScreenState extends State<IncomingOrdersScreen> {
  Future<List<Map<String, dynamic>>> fetchTailorOrders() async {
    final currentUser = FirebaseAuth.instance.currentUser;

    if (currentUser == null) {
      throw Exception("Tailor not logged in");
    }

    final tailorId = currentUser.uid;

    QuerySnapshot snapshot =
        await FirebaseFirestore.instance
            .collection('orders')
            .where('tailorId', isEqualTo: tailorId)
            .orderBy('timestamp', descending: true)
            .get();

    return snapshot.docs.map((doc) {
      final data = doc.data() as Map<String, dynamic>;

      return {
        ...data,

        'phoneNumber': data['phoneNumber'] ?? 'N/A',

        'selectedColor': data['selectedColor'] ?? 'N/A',

        'selectedFabricType': data['selectedFabricType'] ?? 'N/A',

        'selectedTexture': data['selectedTexture'] ?? 'N/A',

        'price': data['price'] ?? 'N/A',

        'estimatedDeliveryDate': data['estimatedDeliveryDate'] ?? 'N/A',

        // No change needed here for fabricName/Description as we'll handle display logic
      };
    }).toList();
  }

  Widget buildMeasurementBox(Map<String, dynamic> measurements) {
    final measurementKeys = ['chest', 'waist', 'arm', 'length'];

    return Wrap(
      spacing: 10,

      runSpacing: 10,

      children:
          measurementKeys.map((key) {
            return Container(
              width: 80,

              height: 80,

              padding: const EdgeInsets.all(8),

              decoration: BoxDecoration(
                // Changed color to match the desired cyan theme
                color: Colors.cyan.shade100, // Light cyan background

                borderRadius: BorderRadius.circular(12),

                border: Border.all(
                  color: Colors.cyan.shade700,
                ), // Darker cyan border
              ),

              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,

                children: [
                  Text(
                    key.toUpperCase(),

                    style: TextStyle(
                      fontWeight: FontWeight.bold,

                      fontSize: 13,

                      color: Colors.cyan.shade900, // Darkest cyan for text
                    ),
                  ),

                  const SizedBox(height: 6),

                  Text(
                    measurements[key]?.toString() ?? 'N/A',

                    style: const TextStyle(
                      fontSize: 16,

                      color: Colors.black87, // Keep text readable on light cyan

                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.cyan,

        title: const Align(
          alignment: Alignment.centerLeft,

          child: Padding(
            padding: EdgeInsets.only(left: 0),

            child: Text("Incoming Orders"),
          ),
        ),
      ),

      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: fetchTailorOrders(),

        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: Colors.cyan),
            );
          } else if (snapshot.hasError) {
            return Center(child: Text("Error: ${snapshot.error}"));
          } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text("No orders assigned yet."));
          }

          final orders = snapshot.data!;

          return ListView.builder(
            padding: const EdgeInsets.all(12),

            itemCount: orders.length,

            itemBuilder: (context, index) {
              final order = orders[index];

              final measurements =
                  order['measurements'] as Map<String, dynamic>? ?? {};

              final String phoneNumber = order['phoneNumber'] ?? 'N/A';

              final String selectedColor = order['selectedColor'] ?? 'N/A';

              final String selectedFabricType =
                  order['selectedFabricType'] ?? 'N/A';

              final String selectedTexture = order['selectedTexture'] ?? 'N/A';
              final fabricPrice = order['fabricPrice'] ?? 0;

              final String? fabricName = order['fabricName'];

              final String? fabricDescription = order['fabricDescription'];

              final String estimatedDeliveryDate =
                  order['estimatedDeliveryDate'] ?? 'N/A';

              String fabricDisplayText = '';

              if (fabricName != null && fabricName.isNotEmpty) {
                fabricDisplayText = fabricName;

                if (fabricDescription != null && fabricDescription.isNotEmpty) {
                  fabricDisplayText += ' - $fabricDescription';
                }
              } else {
                if (fabricDescription != null && fabricDescription.isNotEmpty) {
                  fabricDisplayText =
                      fabricDescription; // Show description if name is missing but description exists
                } else {
                  fabricDisplayText =
                      'N/A'; // Fallback if both are missing, just in case
                }
              }

              return Container(
                margin: const EdgeInsets.only(bottom: 15),

                decoration: BoxDecoration(
                  // Changed main container color to match the desired cyan theme
                  color: Colors.cyan, // Solid cyan background for the main card

                  borderRadius: BorderRadius.circular(16),

                  // Removed explicit border as solid color will cover it unless desired

                  // border: Border.all(color: Colors.cyan.shade300),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.cyan.shade200, // Lighter shadow color

                      blurRadius: 8,

                      offset: const Offset(0, 3),
                    ),
                  ],
                ),

                child: Padding(
                  padding: const EdgeInsets.all(16),

                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,

                    children: [
                      // Order ID as a main heading
                      Text(
                        "Order ID: ${order['orderId'] ?? 'N/A'}",

                        style: const TextStyle(
                          fontSize: 22, // Increased font size for heading

                          fontWeight: FontWeight.bold, // Made bold

                          color: Colors.white,
                        ),
                      ),

                      const SizedBox(
                        height: 12,
                      ), // Increased space after heading

                      Text(
                        order['customerName'] ?? 'Customer',

                        style: const TextStyle(
                          fontSize: 18,

                          fontWeight: FontWeight.bold,

                          color: Colors.white,
                        ),
                      ),

                      const SizedBox(height: 6),

                      // Improved readability for other texts
                      _buildInfoRow("Fabric", fabricDisplayText),

                      _buildInfoRow(
                        "Delivery Address",

                        order['deliveryAddress'] ?? 'N/A',
                      ),

                      _buildInfoRow("Phone Number", phoneNumber),
                      _buildInfoRow("fabricPrice", 'PKR $fabricPrice'),

                      _buildInfoRow("Color", selectedColor),

                      _buildInfoRow("Fabric Type", selectedFabricType),

                      _buildInfoRow("Texture", selectedTexture),

                      _buildInfoRow(
                        "Estimated Delivery",
                        estimatedDeliveryDate,
                      ),

                      const SizedBox(height: 12),

                      const Text(
                        "Measurements",

                        style: TextStyle(
                          fontWeight: FontWeight.w600,

                          fontSize: 16,

                          color: Colors.white,
                        ),
                      ),

                      const SizedBox(height: 8),

                      buildMeasurementBox(measurements),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  // Helper widget to build consistent info rows for better readability

  Widget _buildInfoRow(String title, String value) {
    return Padding(
      padding: const EdgeInsets.only(
        bottom: 4.0,
      ), // Add some bottom padding for spacing
      child: Text.rich(
        TextSpan(
          style: const TextStyle(
            color: Colors.white,

            fontSize: 15,
          ), // Adjusted font size for readability

          children: [
            TextSpan(
              text: "$title: ",

              style: const TextStyle(fontWeight: FontWeight.bold),
            ),

            TextSpan(text: value),
          ],
        ),
      ),
    );
  }
}
