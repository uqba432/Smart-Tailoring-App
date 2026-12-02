import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class OrderTrackerScreen extends StatefulWidget {
  const OrderTrackerScreen({super.key});

  @override
  State<OrderTrackerScreen> createState() => _OrderTrackerScreenState();
}

class _OrderTrackerScreenState extends State<OrderTrackerScreen> {
  static const Color midnight = Color(0xFF111827);
  static const Color darkCard = Color(0xFF1F2937);
  static const Color champagne = Color(0xFFC6A56B);
  static const Color ivory = Color(0xFFF5F1E8);

  String _value(dynamic value, [String fallback = 'N/A']) {
    if (value == null || value.toString().trim().isEmpty) {
      return fallback;
    }
    return value.toString();
  }

  Color getStatusColor(String status) {
    switch (status.toLowerCase().trim()) {
      case 'pending':
        return const Color(0xFFE7B95B);
      case 'in progress':
        return const Color(0xFF70B7E8);
      case 'ready for delivery':
        return const Color(0xFFB69AE8);
      case 'delivered':
        return const Color(0xFF75C99A);
      default:
        return Colors.white70;
    }
  }

  IconData getStatusIcon(String status) {
    switch (status.toLowerCase().trim()) {
      case 'pending':
        return Icons.hourglass_empty_rounded;
      case 'in progress':
        return Icons.design_services_rounded;
      case 'ready for delivery':
        return Icons.inventory_2_outlined;
      case 'delivered':
        return Icons.local_shipping_outlined;
      default:
        return Icons.info_outline_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: midnight,
      appBar: AppBar(
        backgroundColor: midnight,
        elevation: 0,
        iconTheme: const IconThemeData(color: champagne),
        title: const Text(
          'Order Tracker',
          style: TextStyle(
            color: ivory,
            fontWeight: FontWeight.bold,
            fontSize: 21,
            letterSpacing: 0.5,
          ),
        ),
        centerTitle: true,
      ),
      body: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, authSnapshot) {
          if (authSnapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: champagne),
            );
          }

          if (authSnapshot.hasError) {
            return _messageView(
              icon: Icons.error_outline,
              title: 'Authentication Error',
              message: 'Unable to verify your account. Please try again.',
            );
          }

          final currentUser = authSnapshot.data;

          if (currentUser == null) {
            return _messageView(
              icon: Icons.lock_outline,
              title: 'Login Required',
              message: 'Please log in to see your orders.',
            );
          }

          return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream:
                FirebaseFirestore.instance
                    .collection('orders')
                    .where('customerId', isEqualTo: currentUser.uid)
                    .orderBy('timestamp', descending: true)
                    .snapshots(),
            builder: (context, orderSnapshot) {
              if (orderSnapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(color: champagne),
                );
              }

              if (orderSnapshot.hasError) {
                debugPrint(
                  'Order Tracker Firestore Error: ${orderSnapshot.error}',
                );

                return _messageView(
                  icon: Icons.cloud_off_outlined,
                  title: 'Unable to Load Orders',
                  message:
                      'Something went wrong while loading your orders. Please try again.',
                  buttonText: 'Retry',
                  onPressed: () => setState(() {}),
                );
              }

              if (!orderSnapshot.hasData || orderSnapshot.data!.docs.isEmpty) {
                return _messageView(
                  icon: Icons.shopping_bag_outlined,
                  title: 'No Orders Found',
                  message:
                      'Your orders will appear here once you place an order.',
                );
              }

              final orders = orderSnapshot.data!.docs;

              return LayoutBuilder(
                builder: (context, constraints) {
                  final horizontalPadding =
                      constraints.maxWidth > 900 ? 40.0 : 16.0;

                  return ListView.builder(
                    padding: EdgeInsets.symmetric(
                      horizontal: horizontalPadding,
                      vertical: 20,
                    ),
                    itemCount: orders.length,
                    itemBuilder: (context, index) {
                      final order = orders[index].data();

                      return Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 850),
                          child: _orderCard(order),
                        ),
                      );
                    },
                  );
                },
              );
            },
          );
        },
      ),
    );
  }

  Widget _orderCard(Map<String, dynamic> order) {
    final orderId = _value(order['orderId']);
    final status = _value(order['status'], 'pending');
    final fabricName = _value(order['fabricName']);
    final fabricPrice = _value(order['fabricPrice'], '0');
    final tailor = _value(order['tailorName']);
    final deliveryAddress = _value(order['deliveryAddress']);
    final estimatedDate = _value(order['estimatedDeliveryDate']);
    final phoneNumber = _value(order['phoneNumber']);
    final selectedColor = _value(order['selectedColor']);
    final fabricType = _value(order['selectedFabricType']);
    final texture = _value(order['selectedTexture']);

    final statusColor = getStatusColor(status);

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: darkCard,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: champagne.withOpacity(0.55), width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.20),
            blurRadius: 15,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Order heading
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: champagne.withOpacity(0.13),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: const Icon(
                    Icons.shopping_bag_outlined,
                    color: champagne,
                    size: 25,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'ORDER DETAILS',
                        style: TextStyle(
                          color: champagne,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        orderId,
                        style: const TextStyle(
                          color: ivory,
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                        softWrap: true,
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 20),

            // Status
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              decoration: BoxDecoration(
                color: statusColor.withOpacity(0.10),
                borderRadius: BorderRadius.circular(13),
                border: Border.all(color: statusColor.withOpacity(0.45)),
              ),
              child: Row(
                children: [
                  Icon(getStatusIcon(status), color: statusColor, size: 21),
                  const SizedBox(width: 10),
                  const Text(
                    'Order Status',
                    style: TextStyle(color: ivory, fontWeight: FontWeight.w600),
                  ),
                  const Spacer(),
                  Flexible(
                    child: Text(
                      status.toUpperCase(),
                      textAlign: TextAlign.end,
                      style: TextStyle(
                        color: statusColor,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            const Text(
              'FABRIC INFORMATION',
              style: TextStyle(
                color: champagne,
                fontWeight: FontWeight.bold,
                fontSize: 12,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 12),

            _detailRow(Icons.palette_outlined, 'Fabric', fabricName),
            _detailRow(Icons.payments_outlined, 'Price', 'Rs. $fabricPrice'),
            _detailRow(Icons.color_lens_outlined, 'Color', selectedColor),
            _detailRow(Icons.style_outlined, 'Fabric Type', fabricType),
            _detailRow(Icons.texture_outlined, 'Texture', texture),

            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Divider(color: Colors.white12, height: 1),
            ),

            const Text(
              'TAILOR & DELIVERY',
              style: TextStyle(
                color: champagne,
                fontWeight: FontWeight.bold,
                fontSize: 12,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 12),

            _detailRow(Icons.person_outline, 'Tailor', tailor),
            _detailRow(Icons.phone_outlined, 'Phone Number', phoneNumber),
            _detailRow(
              Icons.calendar_month_outlined,
              'Estimated Delivery',
              estimatedDate,
            ),
            _detailRow(
              Icons.location_on_outlined,
              'Delivery Address',
              deliveryAddress,
            ),
          ],
        ),
      ),
    );
  }

  Widget _detailRow(IconData icon, String title, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: champagne, size: 19),
          const SizedBox(width: 11),
          SizedBox(
            width: 125,
            child: Text(
              title,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: ivory,
                fontSize: 13,
                fontWeight: FontWeight.w600,
                height: 1.4,
              ),
              softWrap: true,
            ),
          ),
        ],
      ),
    );
  }

  Widget _messageView({
    required IconData icon,
    required String title,
    required String message,
    String? buttonText,
    VoidCallback? onPressed,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: champagne.withOpacity(0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: champagne, size: 42),
            ),
            const SizedBox(height: 20),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: ivory,
                fontSize: 21,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 9),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 14,
                height: 1.5,
              ),
            ),
            if (buttonText != null && onPressed != null) ...[
              const SizedBox(height: 22),
              ElevatedButton(
                onPressed: onPressed,
                style: ElevatedButton.styleFrom(
                  backgroundColor: champagne,
                  foregroundColor: midnight,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 28,
                    vertical: 13,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  buttonText,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
