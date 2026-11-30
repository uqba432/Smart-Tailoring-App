import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart'; // Import Firebase Auth
import 'package:intl/intl.dart';

class CompletedOrdersScreen extends StatelessWidget {
  const CompletedOrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Get the current logged-in user's UID (tailor ID)
    final String? currentTailorId = FirebaseAuth.instance.currentUser?.uid;

    // Handle the case where no tailor is logged in
    if (currentTailorId == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text(
            'Completed Orders',
            style: TextStyle(color: Colors.black),
          ),
          backgroundColor: Colors.cyan,
          iconTheme: const IconThemeData(color: Colors.black),
          elevation: 1,
        ),
        backgroundColor: Colors.white,
        body: const Center(
          child: Text(
            "Please log in to view your completed orders.",
            style: TextStyle(fontSize: 16, color: Colors.grey),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Completed Orders',
          style: TextStyle(color: Colors.black),
        ),
        backgroundColor: Colors.cyan,
        iconTheme: const IconThemeData(color: Colors.black),
        elevation: 1,
      ),
      backgroundColor: Colors.white,
      body: StreamBuilder<QuerySnapshot>(
        // Stream to fetch orders where status is 'Delivered'
        stream:
            FirebaseFirestore.instance
                .collection('orders')
                .where(
                  'status',
                  isEqualTo: 'Delivered',
                ) // Filter for 'Delivered' status
                .where(
                  'tailorId',
                  isEqualTo: currentTailorId,
                ) // Filter by the current tailor's ID
                .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(
              child: Text(
                "No completed orders found for this tailor yet.",
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
            );
          }

          final completedOrders = snapshot.data!.docs;

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: completedOrders.length,
            itemBuilder: (context, index) {
              final order =
                  completedOrders[index].data() as Map<String, dynamic>;

              // Extract order details (using default values for safety)
              final orderId = order['orderId'] ?? 'N/A';
              final customerName =
                  order['customerName'] ??
                  'N/A'; // Assuming you have a customerName field
              final fabricName = order['fabricName'] ?? 'N/A';
              final fabricPrice = order['fabricPrice'] ?? 0;
              final deliveryAddress = order['deliveryAddress'] ?? 'N/A';
              final phoneNumber = order['phoneNumber'] ?? 'N/A';
              final selectedColor = order['selectedColor'] ?? 'N/A';
              final selectedFabricType = order['selectedFabricType'] ?? 'N/A';
              final selectedTexture = order['selectedTexture'] ?? 'N/A';
              final timestamp = order['timestamp'] as Timestamp?;

              final deliveredDate =
                  timestamp != null
                      ? DateFormat(
                        'dd/MM/yyyy',
                      ).format(timestamp.toDate().toLocal())
                      : 'N/A';

              return Card(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                color: Colors.cyan, // Changed to a direct cyan color
                elevation: 5,
                margin: const EdgeInsets.symmetric(vertical: 8),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Order ID: $orderId",
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                          color:
                              Colors
                                  .white, // Changed to white for better contrast on cyan
                        ),
                      ),
                      const SizedBox(height: 8),
                      buildInfoRow(
                        Icons.person,
                        "Customer:",
                        customerName,
                        textColor: Colors.white,
                      ), // Added textColor
                      buildInfoRow(
                        Icons.phone,
                        "Phone:",
                        phoneNumber,
                        textColor: Colors.white,
                      ), // Added textColor
                      buildInfoRow(
                        Icons.palette,
                        "Fabric:",
                        fabricName,
                        textColor: Colors.white,
                      ), // Added textColor
                      buildInfoRow(
                        Icons.attach_money,
                        "Price:",
                        "Rs. $fabricPrice",
                        textColor: Colors.white,
                      ),
                      buildInfoRow(
                        Icons.color_lens,
                        "Color:",
                        selectedColor,
                        textColor: Colors.white,
                      ),
                      buildInfoRow(
                        Icons.style,
                        "Fabric Type:",
                        selectedFabricType,
                        textColor: Colors.white,
                      ),
                      buildInfoRow(
                        Icons.texture,
                        "Texture:",
                        selectedTexture,
                        textColor: Colors.white,
                      ),
                      // Modified to handle wrapping for delivery address
                      buildInfoRow(
                        Icons.location_on,
                        "Delivery Address:",
                        deliveryAddress,
                        textColor: Colors.white,
                        isAddress: true, // New parameter
                      ),
                      buildInfoRow(
                        Icons.calendar_today,
                        "Delivered On:",
                        deliveredDate,
                        textColor: Colors.white,
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Icon(
                            Icons.check_circle,
                            color: Colors.white, // Changed to white
                            size: 20,
                          ),
                          const SizedBox(width: 5),
                          const Text(
                            "Status: Delivered",
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: Colors.white, // Changed to white
                            ),
                          ),
                        ],
                      ),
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

  Widget buildInfoRow(
    IconData icon,
    String label,
    String value, {
    Color textColor = Colors.black87,
    bool isAddress = false, // New parameter to control address wrapping
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: textColor, size: 18), // Use textColor for icon
          const SizedBox(width: 8),
          // Use Flexible and Expanded for wrapping long text like addresses
          Expanded(
            // Expanded takes up the remaining space
            child: Text.rich(
              TextSpan(
                style: TextStyle(
                  color: textColor,
                  fontSize: 15,
                ), // Use textColor for TextSpan
                children: [
                  TextSpan(
                    text: label,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  TextSpan(text: value),
                ],
              ),
              softWrap: true, // Allow text to wrap
              maxLines:
                  isAddress
                      ? null
                      : 1, // Null for unlimited lines if it's an address, else 1
              overflow:
                  TextOverflow.visible, // Make overflow visible so it wraps
            ),
          ),
        ],
      ),
    );
  }
}
