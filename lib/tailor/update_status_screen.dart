import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart'; // Import Firestore

class UpdateStatusScreen extends StatefulWidget {
  const UpdateStatusScreen({super.key});

  @override
  _UpdateStatusScreenState createState() => _UpdateStatusScreenState();
}

class _UpdateStatusScreenState extends State<UpdateStatusScreen> {
  final List<String> statuses = [
    'In Progress',
    'Ready for Delivery',
    'Delivered',
  ];
  String? selectedStatus;
  final TextEditingController orderIdController = TextEditingController();

  Future<void> updateStatus() async {
    // Made async
    if (orderIdController.text.isNotEmpty && selectedStatus != null) {
      try {
        // Assume you have an 'orders' collection in Firestore
        // And each order document has an 'orderId' field and a 'status' field
        await FirebaseFirestore.instance
            .collection('orders')
            .where('orderId', isEqualTo: orderIdController.text)
            .get()
            .then((snapshot) {
              if (snapshot.docs.isNotEmpty) {
                // Assuming orderId is unique, update the first matching document
                snapshot.docs.first.reference.update({
                  'status': selectedStatus,
                });
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      '✅ Status "$selectedStatus" updated for Order ID: ${orderIdController.text}',
                    ),
                    backgroundColor: Colors.green,
                  ),
                );
                orderIdController.clear();
                setState(() {
                  selectedStatus = null;
                });
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('❌ Order ID not found.'),
                    backgroundColor: Colors.orange,
                  ),
                );
              }
            });
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Error updating status: $e'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('⚠️ Please enter Order ID and select a status.'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Update Order Status',
          style: TextStyle(color: Colors.black),
        ),
        backgroundColor: Colors.cyan,
        iconTheme: IconThemeData(color: Colors.black),
        elevation: 1,
      ),
      backgroundColor: Colors.white,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Container(
            padding: EdgeInsets.all(20),
            decoration: BoxDecoration(
              // Changed the color of the container to Colors.cyan.shade50 (a very light cyan)
              color: Colors.cyan.shade50, // Light cyan for the card background
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color:
                      Colors
                          .cyan
                          .shade100, // Adjusted shadow color to a lighter cyan
                  blurRadius: 10,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Update Status',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.cyan.shade800, // Darker cyan for heading text
                  ),
                ),
                SizedBox(height: 20),
                TextField(
                  controller: orderIdController,
                  decoration: InputDecoration(
                    labelText: 'Order ID',
                    prefixIcon: Icon(
                      Icons.confirmation_number,
                      color: Colors.cyan,
                    ), // Cyan icon
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(color: Colors.cyan), // Cyan border
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(
                        color: Colors.cyan.shade700,
                        width: 2,
                      ), // Darker cyan focused border
                    ),
                    labelStyle: TextStyle(
                      color: Colors.cyan.shade700,
                    ), // Cyan label text
                  ),
                ),
                SizedBox(height: 20),
                DropdownButtonFormField<String>(
                  value: selectedStatus,
                  hint: Text(
                    'Select Order Status',
                    style: TextStyle(color: Colors.cyan.shade700),
                  ), // Cyan hint text
                  items:
                      statuses.map((status) {
                        return DropdownMenuItem(
                          value: status,
                          child: Text(
                            status,
                            style: TextStyle(color: Colors.black87),
                          ), // Readable status text
                        );
                      }).toList(),
                  onChanged: (value) {
                    setState(() {
                      selectedStatus = value;
                    });
                  },
                  decoration: InputDecoration(
                    prefixIcon: Icon(
                      Icons.assignment_turned_in,
                      color: Colors.cyan,
                    ), // Cyan icon
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(color: Colors.cyan), // Cyan border
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(
                        color: Colors.cyan.shade700,
                        width: 2,
                      ), // Darker cyan focused border
                    ),
                    labelStyle: TextStyle(
                      color: Colors.cyan.shade700,
                    ), // Cyan label text
                  ),
                ),
                SizedBox(height: 30),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: updateStatus,
                    icon: Icon(Icons.update, color: Colors.white),
                    label: Text(
                      'Update Status',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      padding: EdgeInsets.symmetric(vertical: 14),
                      backgroundColor: Colors.cyan, // Keep button solid cyan
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      textStyle: TextStyle(fontSize: 16),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
