import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class IncomingOrdersScreen extends StatefulWidget {
  const IncomingOrdersScreen({super.key});

  @override
  State<IncomingOrdersScreen> createState() => _IncomingOrdersScreenState();
}

class _IncomingOrdersScreenState extends State<IncomingOrdersScreen> {
  static const Color midnight = Color(0xFF111827);
  static const Color champagne = Color(0xFFC6A56B);
  static const Color ivory = Color(0xFFF5F1E8);
  static const Color olive = Color(0xFF26352F);
  static const Color muted = Color(0xFF667085);

  late Future<List<Map<String, dynamic>>> ordersFuture;

  @override
  void initState() {
    super.initState();
    ordersFuture = fetchTailorOrders();
  }

  // BACK TO TAILOR DASHBOARD
  void _goToDashboard() {
    Navigator.of(
      context,
    ).pushNamedAndRemoveUntil('/tailor_dashboard', (route) => false);
  }

  // FETCH ORDERS
  Future<List<Map<String, dynamic>>> fetchTailorOrders() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw Exception('Tailor not logged in');
    }

    final snapshot =
        await FirebaseFirestore.instance
            .collection('orders')
            .where('tailorId', isEqualTo: user.uid)
            .orderBy('timestamp', descending: true)
            .get();

    return snapshot.docs.map((doc) {
      return {...doc.data(), 'documentId': doc.id};
    }).toList();
  }

  // REFRESH
  Future<void> _refreshOrders() async {
    final future = fetchTailorOrders();

    setState(() {
      ordersFuture = future;
    });

    await future;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ivory,
      appBar: AppBar(
        backgroundColor: midnight,
        elevation: 0,
        automaticallyImplyLeading: false,
        leading: IconButton(
          tooltip: 'Back to Dashboard',
          onPressed: _goToDashboard,
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: champagne),
        ),
        title: const Text(
          'Incoming Orders',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _refreshOrders,
            icon: const Icon(Icons.refresh_rounded, color: champagne),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: FutureBuilder<List<Map<String, dynamic>>>(
          future: ordersFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(color: champagne),
              );
            }

            if (snapshot.hasError) {
              return _buildError(snapshot.error.toString());
            }

            if (!snapshot.hasData || snapshot.data!.isEmpty) {
              return _buildEmpty();
            }

            final orders = snapshot.data!;

            return RefreshIndicator(
              color: champagne,
              onRefresh: _refreshOrders,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(18),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1100),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildHeader(orders.length),
                        const SizedBox(height: 22),
                        ...List.generate(
                          orders.length,
                          (index) => _buildOrderCard(orders[index], index),
                        ),
                        const SizedBox(height: 20),
                        _buildFooter(),
                      ],
                    ),
                  ),
                ),
              ),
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
                  'Order Management',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  '$totalOrders incoming orders available',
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
              Icons.shopping_bag_outlined,
              color: champagne,
              size: 31,
            ),
          ),
        ],
      ),
    );
  }

  // ORDER CARD
  Widget _buildOrderCard(Map<String, dynamic> order, int index) {
    final measurements = order['measurements'] as Map<String, dynamic>? ?? {};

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
                    'Order ID: ${order['orderId'] ?? order['documentId']}',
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
                        order['customerName']?.toString() ?? 'Customer',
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
                  Icons.location_on_outlined,
                  'Delivery Address',
                  order['deliveryAddress']?.toString() ?? 'N/A',
                ),
                _buildInfoRow(
                  Icons.phone_outlined,
                  'Phone Number',
                  order['phoneNumber']?.toString() ?? 'N/A',
                ),

                const SizedBox(height: 15),
                _buildDivider(),
                const SizedBox(height: 15),

                _buildSectionTitle('FABRIC DETAILS', Icons.texture_outlined),
                const SizedBox(height: 12),

                _buildInfoRow(
                  Icons.checkroom_outlined,
                  'Fabric',
                  order['fabricName']?.toString() ?? 'N/A',
                ),
                _buildInfoRow(
                  Icons.payments_outlined,
                  'Fabric Price',
                  'PKR ${order['fabricPrice'] ?? 'N/A'}',
                ),
                _buildInfoRow(
                  Icons.palette_outlined,
                  'Color',
                  order['color']?.toString() ?? 'N/A',
                ),
                _buildInfoRow(
                  Icons.category_outlined,
                  'Fabric Type',
                  order['fabricType']?.toString() ?? 'N/A',
                ),
                _buildInfoRow(
                  Icons.layers_outlined,
                  'Texture',
                  order['texture']?.toString() ?? 'N/A',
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
                  'Estimated Delivery',
                  order['estimatedDeliveryDate']?.toString() ?? 'N/A',
                ),

                const SizedBox(height: 18),
                _buildDivider(),
                const SizedBox(height: 18),

                _buildSectionTitle(
                  'CUSTOMER MEASUREMENTS',
                  Icons.straighten_outlined,
                ),
                const SizedBox(height: 13),

                _buildMeasurementBox(measurements),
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

  // MEASUREMENTS
  Widget _buildMeasurementBox(Map<String, dynamic> measurements) {
    final keys = ['chest', 'waist', 'arm', 'length'];

    return LayoutBuilder(
      builder: (context, constraints) {
        const spacing = 10.0;
        final boxWidth = (constraints.maxWidth - spacing * 3) / 4;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children:
              keys.map((key) {
                return Container(
                  width: boxWidth,
                  constraints: const BoxConstraints(minHeight: 82),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: ivory,
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(
                      color: champagne.withValues(alpha: 0.55),
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        key.toUpperCase(),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: olive,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        measurements[key]?.toString() ?? 'N/A',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: midnight,
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
        );
      },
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
            const Icon(Icons.shopping_bag_outlined, size: 65, color: champagne),
            const SizedBox(height: 20),
            const Text(
              'No Incoming Orders',
              style: TextStyle(
                color: midnight,
                fontSize: 21,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'New customer orders will appear here.',
              textAlign: TextAlign.center,
              style: TextStyle(color: muted, fontSize: 13),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: _refreshOrders,
              icon: const Icon(Icons.refresh),
              label: const Text('Refresh'),
              style: ElevatedButton.styleFrom(
                backgroundColor: midnight,
                foregroundColor: champagne,
              ),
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
            const SizedBox(height: 18),
            ElevatedButton.icon(
              onPressed: _refreshOrders,
              icon: const Icon(Icons.refresh),
              label: const Text('Try Again'),
              style: ElevatedButton.styleFrom(
                backgroundColor: midnight,
                foregroundColor: champagne,
              ),
            ),
          ],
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
