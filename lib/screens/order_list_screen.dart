import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

class OrderListScreen extends StatefulWidget {
  const OrderListScreen({super.key});

  @override
  _OrderListScreenState createState() => _OrderListScreenState();
}

class _OrderListScreenState extends State<OrderListScreen> {
  List<Map<String, dynamic>> orders = [];
  bool isLoading = true;
  User? currentUser;

  @override
  void initState() {
    super.initState();
    currentUser = FirebaseAuth.instance.currentUser;
    fetchOrdersFromFirestore();
  }

  Future<void> fetchOrdersFromFirestore() async {
    if (currentUser == null) {
      print('No user logged in');
      setState(() {
        orders = [];
        isLoading = false;
      });
      return;
    }

    try {
      QuerySnapshot snapshot =
          await FirebaseFirestore.instance
              .collection('orders')
              .where('customerId', isEqualTo: currentUser!.uid)
              .orderBy('timestamp', descending: true)
              .get();

      setState(() {
        orders =
            snapshot.docs.map((doc) {
              Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
              return {
                'orderId': data['orderId'] ?? '',
                'fabricName': data['fabricName'] ?? 'N/A',
                'tailorName': data['tailorName'] ?? 'N/A',
                'deliveryAddress': data['deliveryAddress'] ?? 'N/A',
                'phoneNumber': data['phoneNumber'] ?? 'N/A',
                'orderData': data,
                'selectedColor': data['selectedColor'] ?? 'N/A',
                'selectedFabricType': data['selectedFabricType'] ?? 'N/A',
                'selectedTexture': data['selectedTexture'] ?? 'N/A',
                'status': data['status'] ?? 'N/A', // Ensure status is fetched
              };
            }).toList();
        isLoading = false;
      });
    } catch (e) {
      print('Error fetching orders: $e');
      setState(() {
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.cyan,
        title: const Text(
          "My Orders",
          style: TextStyle(
            color: Colors.black,
          ), // App bar title text color set to black
        ),
        iconTheme: const IconThemeData(
          color: Colors.black,
        ), // Back button color set to black
      ),
      body:
          isLoading
              ? const Center(
                child: CircularProgressIndicator(color: Colors.cyan),
              ) // Cyan spinner
              : orders.isEmpty
              ? const Center(child: Text("No orders found."))
              : ListView.builder(
                itemCount: orders.length,
                itemBuilder: (context, index) {
                  final order = orders[index];
                  final String orderId = order['orderId'] ?? '';
                  final String fabricName = order['fabricName'] ?? 'N/A';
                  final String tailorName = order['tailorName'] ?? 'N/A';
                  final String deliveryAddress =
                      order['deliveryAddress'] ?? 'N/A';
                  final String phoneNumber = order['phoneNumber'] ?? 'N/A';
                  final String selectedColor = order['selectedColor'] ?? 'N/A';
                  final String selectedFabricType =
                      order['selectedFabricType'] ?? 'N/A';
                  final String selectedTexture =
                      order['selectedTexture'] ?? 'N/A';
                  final String status = order['status'] ?? 'N/A'; // Get status

                  return Card(
                    margin: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    color:
                        Colors
                            .cyan, // Solid cyan background for the main card, matching IncomingOrdersScreen
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(
                        16,
                      ), // Matching IncomingOrdersScreen
                    ),
                    elevation: 5,
                    child: Padding(
                      padding: const EdgeInsets.all(16.0), // Consistent padding
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Order ID: $orderId",
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 18, // Slightly larger for emphasis
                              color:
                                  Colors.white, // White text on cyan background
                            ),
                          ),
                          const SizedBox(height: 8), // Spacing
                          _buildInfoRow("Fabric", fabricName),
                          _buildInfoRow("Tailor", tailorName),
                          _buildInfoRow("Delivery", deliveryAddress),
                          _buildInfoRow("Phone", phoneNumber),
                          _buildInfoRow("Color", selectedColor),
                          _buildInfoRow("Fabric Type", selectedFabricType),
                          _buildInfoRow("Texture", selectedTexture),
                          _buildInfoRow("Status", status), // Display status
                          const SizedBox(height: 8),
                          Align(
                            alignment: Alignment.bottomRight,
                            child: TextButton(
                              onPressed: () {
                                _showOrderDetailsDialog(context, order);
                              },
                              style: TextButton.styleFrom(
                                backgroundColor:
                                    Colors.cyan.shade700, // Darker cyan button
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 8,
                                ),
                              ),
                              child: const Text(
                                'View Details',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ), // White button text
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
    );
  }

  // Helper widget for consistent info rows in the card
  Widget _buildInfoRow(String title, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4.0),
      child: Text.rich(
        TextSpan(
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
          ), // White text for readability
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

  void _showOrderDetailsDialog(
    BuildContext context,
    Map<String, dynamic> order,
  ) {
    final String orderId = order['orderId'] ?? '';
    final String fabricName = order['fabricName'] ?? 'N/A';
    final String tailorName = order['tailorName'] ?? 'N/A';
    final String deliveryAddress = order['deliveryAddress'] ?? 'N/A';
    final String phoneNumber = order['phoneNumber'] ?? 'N/A';
    final String selectedColor = order['selectedColor'] ?? 'N/A';
    final String selectedFabricType = order['selectedFabricType'] ?? 'N/A';
    final String selectedTexture = order['selectedTexture'] ?? 'N/A';
    final String status = order['status'] ?? 'N/A'; // Get status for dialog

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor:
              Colors.cyan.shade50, // Light cyan background for dialog
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Text(
            'Order Details',
            style: TextStyle(
              color: Colors.cyan.shade900,
              fontWeight: FontWeight.bold,
            ), // Darker cyan for dialog title
          ),
          content: SingleChildScrollView(
            child: ListBody(
              children: <Widget>[
                _buildDialogInfoRow('Order ID', orderId),
                _buildDialogInfoRow('Fabric', fabricName),
                _buildDialogInfoRow('Tailor', tailorName),
                _buildDialogInfoRow('Delivery Address', deliveryAddress),
                _buildDialogInfoRow('Phone Number', phoneNumber),
                _buildDialogInfoRow('Color', selectedColor),
                _buildDialogInfoRow('Fabric Type', selectedFabricType),
                _buildDialogInfoRow('Texture', selectedTexture),
                _buildDialogInfoRow(
                  'Status',
                  status,
                ), // Display status in dialog
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: Text(
                'Close',
                style: TextStyle(
                  color: Colors.cyan.shade700,
                  fontWeight: FontWeight.bold,
                ), // Darker cyan for close button
              ),
            ),
          ],
        );
      },
    );
  }

  // Helper widget for consistent info rows in the dialog
  Widget _buildDialogInfoRow(String title, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Text.rich(
        TextSpan(
          style: const TextStyle(color: Colors.black87, fontSize: 15),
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
