import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class OrderTrackerScreen extends StatefulWidget {
  const OrderTrackerScreen({super.key});

  @override
  _OrderTrackerScreenState createState() => _OrderTrackerScreenState();
}

class _OrderTrackerScreenState extends State<OrderTrackerScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "Order Tracker",
          style: TextStyle(
            color: Colors.black,
          ), // Your original black title color
        ),
        backgroundColor: Colors.cyan, // Your original app bar color
        iconTheme: const IconThemeData(
          color: Colors.black,
        ), // Ensure back button is black
      ),
      body: StreamBuilder<User?>(
        // This StreamBuilder listens for Firebase authentication state changes.
        // It provides the User object (or null if not logged in) whenever the state changes.
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, authSnapshot) {
          if (authSnapshot.connectionState == ConnectionState.waiting) {
            // Show a cyan circular progress indicator while waiting for auth state
            return const Center(
              child: CircularProgressIndicator(color: Colors.cyan),
            );
          }

          final User? currentUser =
              authSnapshot.data; // Get the current user from the stream

          if (currentUser == null) {
            // User not logged in, display your existing message.
            return const Center(
              child: Text("Please log in to see your orders."),
            );
          }

          // If a user is logged in, then proceed to stream their orders from Firestore.
          return StreamBuilder<QuerySnapshot>(
            stream:
                FirebaseFirestore.instance
                    .collection('orders')
                    .where('customerId', isEqualTo: currentUser.uid)
                    .orderBy('timestamp', descending: true)
                    .snapshots(), // Use snapshots() for real-time updates
            builder: (context, orderSnapshot) {
              if (orderSnapshot.connectionState == ConnectionState.waiting) {
                // Show a cyan circular progress indicator while waiting for order data
                return const Center(
                  child: CircularProgressIndicator(color: Colors.cyan),
                );
              }

              if (!orderSnapshot.hasData || orderSnapshot.data!.docs.isEmpty) {
                return const Center(child: Text("No orders found."));
              }

              final orders = orderSnapshot.data!.docs;

              return ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: orders.length,
                itemBuilder: (context, index) {
                  final order = orders[index].data() as Map<String, dynamic>;
                  final orderId = order['orderId'] ?? '';
                  final status = order['status'] ?? 'pending';
                  final fabricName = order['fabricName'] ?? '';
                  final fabricPrice = order['fabricPrice'] ?? 0;
                  final deliveryAddress = order['deliveryAddress'] ?? '';
                  final tailor = order['tailorName'] ?? '';
                  // Fetching estimatedDeliveryDate directly
                  final String estimatedDeliveryDate =
                      order['estimatedDeliveryDate'] ?? 'N/A';
                  final String phoneNumber = order['phoneNumber'] ?? 'N/A';
                  final String selectedColor = order['selectedColor'] ?? 'N/A';
                  final String selectedFabricType =
                      order['selectedFabricType'] ?? 'N/A';
                  final String selectedTexture =
                      order['selectedTexture'] ?? 'N/A';

                  return Card(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    color: Colors.cyan, // Your existing color
                    elevation: 5,
                    margin: const EdgeInsets.symmetric(vertical: 8),
                    child: ListTile(
                      contentPadding: const EdgeInsets.all(16),
                      title: Text(
                        "Order ID: $orderId",
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: Colors.white, // Your existing color
                        ),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 8),
                          // Status row with icon
                          Row(
                            children: [
                              Icon(
                                getStatusIcon(status),
                                color: getStatusColor(status),
                                size: 18,
                              ),
                              const SizedBox(width: 5),
                              Text.rich(
                                TextSpan(
                                  style: const TextStyle(
                                    color: Colors.white, // Your existing color
                                  ),
                                  children: [
                                    const TextSpan(
                                      text: "Status: ",
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    TextSpan(
                                      text: status,
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: getStatusColor(status),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          // Fabric row with icon
                          Row(
                            children: [
                              const Icon(
                                Icons.palette,
                                color: Colors.white70, // Your existing color
                                size: 18,
                              ),
                              const SizedBox(width: 5),
                              Text.rich(
                                TextSpan(
                                  style: const TextStyle(
                                    color: Colors.white, // Your existing color
                                  ),
                                  children: [
                                    const TextSpan(
                                      text: "Fabric: ",
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    TextSpan(text: fabricName),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          // Price row with icon
                          Row(
                            children: [
                              const Icon(
                                Icons.attach_money,
                                color: Colors.white70, // Your existing color
                                size: 18,
                              ),
                              const SizedBox(width: 5),
                              Text.rich(
                                TextSpan(
                                  style: const TextStyle(
                                    color: Colors.white, // Your existing color
                                  ),
                                  children: [
                                    const TextSpan(
                                      text: "Price: Rs. ",
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    TextSpan(text: "$fabricPrice"),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          // Tailor row with icon
                          Row(
                            children: [
                              const Icon(
                                Icons.person,
                                color: Colors.white70, // Your existing color
                                size: 18,
                              ),
                              const SizedBox(width: 5),
                              Text.rich(
                                TextSpan(
                                  style: const TextStyle(
                                    color: Colors.white, // Your existing color
                                  ),
                                  children: [
                                    const TextSpan(
                                      text: "Tailor: ",
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    TextSpan(text: tailor),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          // Delivery Address row with icon (Updated for left-aligned wrapping)
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.location_on,
                                color: Colors.white70, // Your existing color
                                size: 18,
                              ),
                              const SizedBox(width: 5),
                              Expanded(
                                child: Text.rich(
                                  TextSpan(
                                    style: const TextStyle(
                                      color:
                                          Colors.white, // Your existing color
                                    ), // Default text style
                                    children: [
                                      const TextSpan(
                                        text: "Delivery: ", // Label
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                        ), // Make label bold
                                      ),
                                      TextSpan(
                                        text: deliveryAddress, // Value
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          // Estimated Delivery row with icon (Updated to use estimatedDeliveryDate)
                          Row(
                            children: [
                              const Icon(
                                Icons.calendar_today,
                                color: Colors.white70, // Your existing color
                                size: 18,
                              ),
                              const SizedBox(width: 5),
                              Text.rich(
                                TextSpan(
                                  style: const TextStyle(
                                    color: Colors.white, // Your existing color
                                  ),
                                  children: [
                                    const TextSpan(
                                      text: "Estimated Delivery: ",
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    TextSpan(text: estimatedDeliveryDate),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          // Phone Number row with icon
                          Row(
                            children: [
                              const Icon(
                                Icons.phone,
                                color: Colors.white70, // Your existing color
                                size: 18,
                              ),
                              const SizedBox(width: 5),
                              Text.rich(
                                TextSpan(
                                  style: const TextStyle(
                                    color: Colors.white, // Your existing color
                                  ),
                                  children: [
                                    const TextSpan(
                                      text: "Phone Number: ",
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    TextSpan(text: phoneNumber),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          // Color row with icon
                          Row(
                            children: [
                              const Icon(
                                Icons.color_lens,
                                color: Colors.white70, // Your existing color
                                size: 18,
                              ),
                              const SizedBox(width: 5),
                              Text.rich(
                                TextSpan(
                                  style: const TextStyle(
                                    color: Colors.white, // Your existing color
                                  ),
                                  children: [
                                    const TextSpan(
                                      text: "Color: ",
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    TextSpan(text: selectedColor),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          // Fabric Type row with icon
                          Row(
                            children: [
                              const Icon(
                                Icons.style,
                                color: Colors.white70, // Your existing color
                                size: 18,
                              ),
                              const SizedBox(width: 5),
                              Text.rich(
                                TextSpan(
                                  style: const TextStyle(
                                    color: Colors.white, // Your existing color
                                  ),
                                  children: [
                                    const TextSpan(
                                      text: "Fabric Type: ",
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    TextSpan(text: selectedFabricType),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          // Texture row with icon
                          Row(
                            children: [
                              const Icon(
                                Icons.texture,
                                color: Colors.white70, // Your existing color
                                size: 18,
                              ),
                              const SizedBox(width: 5),
                              Text.rich(
                                TextSpan(
                                  style: const TextStyle(
                                    color: Colors.white, // Your existing color
                                  ),
                                  children: [
                                    const TextSpan(
                                      text: "Texture: ",
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    TextSpan(text: selectedTexture),
                                  ],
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
          );
        },
      ),
    );
  }

  // Get color based on order status (Your existing helper functions)
  Color getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return Colors.yellow;
      case 'in progress':
        return Colors.blue;
      case 'ready for delivery':
        return Colors.deepPurple;
      case 'delivered':
        return Colors.purple;
      default:
        return Colors.grey;
    }
  }

  // Get icon based on order status (Your existing helper functions)
  IconData getStatusIcon(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return Icons.hourglass_empty;
      case 'in progress':
        return Icons.build_circle;
      case 'ready for delivery':
        return Icons.check_circle_outline;
      case 'delivered':
        return Icons.local_shipping_outlined;
      default:
        return Icons.help_outline;
    }
  }
}
