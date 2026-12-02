import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';

class CompletedOrdersScreen extends StatelessWidget {
  const CompletedOrdersScreen({super.key});

  static const Color midnight = Color(0xFF111827);
  static const Color champagne = Color(0xFFC6A56B);
  static const Color ivory = Color(0xFFF5F1E8);
  static const Color olive = Color(0xFF26352F);
  static const Color muted = Color(0xFF667085);

  // BACK TO TAILOR DASHBOARD
  void _goToDashboard(BuildContext context) {
    Navigator.of(
      context,
    ).pushNamedAndRemoveUntil('/tailor_dashboard', (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    final String? currentTailorId = FirebaseAuth.instance.currentUser?.uid;

    return Scaffold(
      backgroundColor: ivory,
      appBar: AppBar(
        backgroundColor: midnight,
        elevation: 0,
        automaticallyImplyLeading: false,
        leading: IconButton(
          tooltip: 'Back to Dashboard',
          onPressed: () => _goToDashboard(context),
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: champagne),
        ),
        title: const Text(
          'Completed Orders',
          style: TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SafeArea(
        child:
            currentTailorId == null
                ? _buildLoginMessage()
                : StreamBuilder<QuerySnapshot>(
                  stream:
                      FirebaseFirestore.instance
                          .collection('orders')
                          .where('status', isEqualTo: 'Delivered')
                          .where('tailorId', isEqualTo: currentTailorId)
                          .snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(
                        child: CircularProgressIndicator(color: champagne),
                      );
                    }

                    if (snapshot.hasError) {
                      return _buildError(snapshot.error.toString());
                    }

                    if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                      return _buildEmpty();
                    }

                    final completedOrders = snapshot.data!.docs;

                    return ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(18),
                      children: [
                        _buildHeader(completedOrders.length),
                        const SizedBox(height: 22),
                        ...List.generate(completedOrders.length, (index) {
                          final order =
                              completedOrders[index].data()
                                  as Map<String, dynamic>;

                          return _buildOrderCard(order, index);
                        }),
                        const SizedBox(height: 15),
                        _buildFooter(),
                      ],
                    );
                  },
                ),
      ),
    );
  }

  // HEADER
  Widget _buildHeader(int totalOrders) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: midnight,
        borderRadius: BorderRadius.circular(23),
        border: Border.all(color: champagne.withValues(alpha: 0.65)),
        boxShadow: [
          BoxShadow(
            color: midnight.withValues(alpha: 0.10),
            blurRadius: 15,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'SMART TAILORING',
                  style: TextStyle(
                    color: champagne,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 2,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Completed Orders',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  '$totalOrders orders successfully delivered',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.75),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 62,
            height: 62,
            decoration: BoxDecoration(
              color: champagne.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: champagne),
            ),
            child: const Icon(
              Icons.task_alt_rounded,
              color: champagne,
              size: 32,
            ),
          ),
        ],
      ),
    );
  }

  // ORDER CARD
  Widget _buildOrderCard(Map<String, dynamic> order, int index) {
    final orderId = order['orderId']?.toString() ?? 'N/A';
    final customerName = order['customerName']?.toString() ?? 'N/A';
    final fabricName = order['fabricName']?.toString() ?? 'N/A';
    final fabricPrice = order['fabricPrice']?.toString() ?? '0';
    final deliveryAddress = order['deliveryAddress']?.toString() ?? 'N/A';
    final phoneNumber = order['phoneNumber']?.toString() ?? 'N/A';

    // Original Firestore field names preserved
    final selectedColor = order['selectedColor']?.toString() ?? 'N/A';
    final selectedFabricType = order['selectedFabricType']?.toString() ?? 'N/A';
    final selectedTexture = order['selectedTexture']?.toString() ?? 'N/A';

    final timestamp = order['timestamp'] as Timestamp?;

    final deliveredDate =
        timestamp != null
            ? DateFormat('dd MMM yyyy').format(timestamp.toDate().toLocal())
            : 'N/A';

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(23),
        border: Border.all(color: const Color(0xFFEAE4D8)),
        boxShadow: [
          BoxShadow(
            color: midnight.withValues(alpha: 0.06),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ORDER HEADER
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: const BoxDecoration(
              color: midnight,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(22),
                topRight: Radius.circular(22),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.receipt_long_outlined,
                  color: champagne,
                  size: 26,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Order ID: $orderId',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Text(
                  '#${index + 1}',
                  style: const TextStyle(
                    color: champagne,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // CUSTOMER NAME
                Row(
                  children: [
                    const Icon(
                      Icons.person_outline_rounded,
                      color: champagne,
                      size: 23,
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        customerName,
                        style: const TextStyle(
                          color: midnight,
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 20),

                _buildSectionTitle(
                  'CUSTOMER INFORMATION',
                  Icons.person_pin_outlined,
                ),
                const SizedBox(height: 12),

                _buildInfoRow(
                  Icons.phone_outlined,
                  'Phone Number',
                  phoneNumber,
                ),
                _buildInfoRow(
                  Icons.location_on_outlined,
                  'Delivery Address',
                  deliveryAddress,
                ),

                const SizedBox(height: 15),
                _buildDivider(),
                const SizedBox(height: 15),

                _buildSectionTitle('FABRIC DETAILS', Icons.texture_outlined),
                const SizedBox(height: 12),

                _buildInfoRow(Icons.checkroom_outlined, 'Fabric', fabricName),
                _buildInfoRow(
                  Icons.payments_outlined,
                  'Fabric Price',
                  'PKR $fabricPrice',
                ),
                _buildInfoRow(Icons.palette_outlined, 'Color', selectedColor),
                _buildInfoRow(
                  Icons.category_outlined,
                  'Fabric Type',
                  selectedFabricType,
                ),
                _buildInfoRow(
                  Icons.layers_outlined,
                  'Texture',
                  selectedTexture,
                ),

                const SizedBox(height: 15),
                _buildDivider(),
                const SizedBox(height: 15),

                _buildSectionTitle(
                  'DELIVERY INFORMATION',
                  Icons.local_shipping_outlined,
                ),
                const SizedBox(height: 12),

                _buildInfoRow(
                  Icons.calendar_month_outlined,
                  'Delivered On',
                  deliveredDate,
                ),

                const SizedBox(height: 20),

                // DELIVERED STATUS
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 15,
                  ),
                  decoration: BoxDecoration(
                    color: olive.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(color: olive.withValues(alpha: 0.25)),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.check_circle_rounded, color: olive, size: 23),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Order Successfully Delivered',
                          style: TextStyle(
                            color: olive,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      Text(
                        'DELIVERED',
                        style: TextStyle(
                          color: olive,
                          fontWeight: FontWeight.bold,
                          fontSize: 10,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // SECTION TITLE
  Widget _buildSectionTitle(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: champagne, size: 19),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              color: olive,
              fontSize: 12,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.8,
            ),
          ),
        ),
      ],
    );
  }

  // INFORMATION ROW
  Widget _buildInfoRow(IconData icon, String title, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 11),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 17, color: muted),
          const SizedBox(width: 10),
          SizedBox(
            width: 125,
            child: Text(
              title,
              style: const TextStyle(
                color: muted,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 5),
          Expanded(
            child: Text(
              value,
              softWrap: true,
              style: const TextStyle(
                color: midnight,
                fontSize: 13,
                fontWeight: FontWeight.w600,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // DIVIDER
  Widget _buildDivider() {
    return Container(
      height: 1,
      width: double.infinity,
      color: const Color(0xFFEAE4D8),
    );
  }

  // EMPTY ORDERS
  Widget _buildEmpty() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(25),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.task_alt_rounded, size: 65, color: champagne),
            const SizedBox(height: 20),
            const Text(
              'No Completed Orders',
              style: TextStyle(
                color: midnight,
                fontSize: 21,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Successfully delivered orders will appear here.',
              textAlign: TextAlign.center,
              style: TextStyle(color: muted, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }

  // ERROR
  Widget _buildError(String error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline_rounded,
              color: Color(0xFFB42318),
              size: 48,
            ),
            const SizedBox(height: 15),
            const Text(
              'Unable to Load Orders',
              style: TextStyle(
                color: midnight,
                fontSize: 19,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              error,
              textAlign: TextAlign.center,
              style: const TextStyle(color: muted, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  // LOGIN MESSAGE
  Widget _buildLoginMessage() {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(25),
        child: Text(
          'Please log in to view your completed orders.',
          textAlign: TextAlign.center,
          style: TextStyle(color: muted, fontSize: 15),
        ),
      ),
    );
  }

  // FOOTER
  Widget _buildFooter() {
    return const Center(
      child: Column(
        children: [
          SizedBox(width: 45, child: Divider(color: champagne, thickness: 2)),
          SizedBox(height: 12),
          Text(
            'SMART TAILORING',
            style: TextStyle(
              color: muted,
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 2,
            ),
          ),
          SizedBox(height: 5),
          Text(
            'Premium Tailor Experience',
            style: TextStyle(color: muted, fontSize: 12),
          ),
        ],
      ),
    );
  }
}
