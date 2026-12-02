import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class OrderListScreen extends StatefulWidget {
  const OrderListScreen({super.key});

  @override
  State<OrderListScreen> createState() => _OrderListScreenState();
}

class _OrderListScreenState extends State<OrderListScreen> {
  // Premium Luxury Theme
  static const Color backgroundColor = Color(0xFF111827);
  static const Color cardColor = Color(0xFF1F2937);
  static const Color goldColor = Color(0xFFC6A56B);
  static const Color ivoryColor = Color(0xFFF5F1E8);
  static const Color mutedColor = Color(0xFF9CA3AF);

  List<Map<String, dynamic>> orders = [];

  bool isLoading = true;
  String? errorMessage;

  User? currentUser;

  @override
  void initState() {
    super.initState();
    currentUser = FirebaseAuth.instance.currentUser;
    fetchOrdersFromFirestore();
  }

  String _getString(dynamic value, [String fallback = 'N/A']) {
    if (value == null) return fallback;

    final result = value.toString().trim();
    return result.isEmpty ? fallback : result;
  }

  Future<void> fetchOrdersFromFirestore() async {
    if (!mounted) return;

    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    currentUser = FirebaseAuth.instance.currentUser;

    if (currentUser == null) {
      if (!mounted) return;

      setState(() {
        orders = [];
        isLoading = false;
        errorMessage = 'Please login to view your orders.';
      });
      return;
    }

    try {
      final snapshot =
          await FirebaseFirestore.instance
              .collection('orders')
              .where('customerId', isEqualTo: currentUser!.uid)
              .orderBy('timestamp', descending: true)
              .get();

      final fetchedOrders =
          snapshot.docs.map((doc) {
            final data = doc.data();

            return <String, dynamic>{
              'orderId': _getString(data['orderId'], doc.id),
              'fabricName': _getString(data['fabricName']),
              'tailorName': _getString(data['tailorName']),
              'deliveryAddress': _getString(data['deliveryAddress']),
              'phoneNumber': _getString(data['phoneNumber']),
              'selectedColor': _getString(data['selectedColor']),
              'selectedFabricType': _getString(data['selectedFabricType']),
              'selectedTexture': _getString(data['selectedTexture']),
              'status': _getString(data['status']),
              'orderData': data,
            };
          }).toList();

      if (!mounted) return;

      setState(() {
        orders = fetchedOrders;
        isLoading = false;
        errorMessage = null;
      });
    } catch (e) {
      debugPrint('Order Fetch Error: $e');

      if (!mounted) return;

      setState(() {
        orders = [];
        isLoading = false;
        errorMessage = 'Unable to load your orders. Please try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: backgroundColor,
        elevation: 0,
        centerTitle: false,
        automaticallyImplyLeading: true,
        iconTheme: const IconThemeData(color: goldColor),
        title: const Text(
          'My Orders',
          style: TextStyle(
            color: ivoryColor,
            fontSize: 21,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.4,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh Orders',
            onPressed: isLoading ? null : fetchOrdersFromFirestore,
            icon: const Icon(Icons.refresh_rounded, color: goldColor),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: SafeArea(child: _buildBody()),
    );
  }

  Widget _buildBody() {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator(color: goldColor));
    }

    if (errorMessage != null) {
      return _buildMessage(
        icon: Icons.cloud_off_rounded,
        title: 'Unable to Load Orders',
        message: errorMessage!,
        showRetry: true,
      );
    }

    if (orders.isEmpty) {
      return _buildMessage(
        icon: Icons.shopping_bag_outlined,
        title: 'No Orders Found',
        message: "You haven't placed any orders yet.",
        showRetry: false,
      );
    }

    return RefreshIndicator(
      color: goldColor,
      backgroundColor: cardColor,
      onRefresh: fetchOrdersFromFirestore,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 18),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 900),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildPageHeading(),
                  const SizedBox(height: 22),
                  ...orders.map((order) => _buildOrderCard(order)),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPageHeading() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF293448), Color(0xFF1F2937)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: goldColor.withOpacity(0.25)),
      ),
      child: Row(
        children: [
          Container(
            height: 50,
            width: 50,
            decoration: BoxDecoration(
              color: goldColor.withOpacity(0.13),
              borderRadius: BorderRadius.circular(15),
            ),
            child: const Icon(
              Icons.receipt_long_rounded,
              color: goldColor,
              size: 26,
            ),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Your Orders',
                  style: TextStyle(
                    color: ivoryColor,
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  '${orders.length} ${orders.length == 1 ? 'order' : 'orders'} in your account',
                  style: const TextStyle(color: mutedColor, fontSize: 13),
                ),
              ],
            ),
          ),
          const Icon(Icons.verified_outlined, color: goldColor, size: 23),
        ],
      ),
    );
  }

  Widget _buildMessage({
    required IconData icon,
    required String title,
    required String message,
    required bool showRetry,
  }) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: goldColor.withOpacity(0.25)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  height: 76,
                  width: 76,
                  decoration: BoxDecoration(
                    color: goldColor.withOpacity(0.10),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: goldColor, size: 36),
                ),
                const SizedBox(height: 20),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: ivoryColor,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: mutedColor,
                    fontSize: 14,
                    height: 1.6,
                  ),
                ),
                if (showRetry) ...[
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton.icon(
                      onPressed: fetchOrdersFromFirestore,
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Try Again'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: goldColor,
                        foregroundColor: backgroundColor,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(13),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOrderCard(Map<String, dynamic> order) {
    final orderId = order['orderId'] as String;
    final status = order['status'] as String;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: goldColor.withOpacity(0.24)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.20),
            blurRadius: 18,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Card Header
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.025),
                border: Border(
                  bottom: BorderSide(color: Colors.white.withOpacity(0.07)),
                ),
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final compact = constraints.maxWidth < 340;

                  final orderHeader = Row(
                    children: [
                      Container(
                        height: 45,
                        width: 45,
                        decoration: BoxDecoration(
                          color: goldColor.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: const Icon(
                          Icons.shopping_bag_outlined,
                          color: goldColor,
                          size: 23,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'ORDER ID',
                              style: TextStyle(
                                color: goldColor,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1.5,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              orderId,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: ivoryColor,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  );

                  final statusWidget = _buildStatusBadge(status);

                  if (compact) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        orderHeader,
                        const SizedBox(height: 15),
                        statusWidget,
                      ],
                    );
                  }

                  return Row(
                    children: [
                      Expanded(child: orderHeader),
                      const SizedBox(width: 10),
                      Flexible(child: statusWidget),
                    ],
                  );
                },
              ),
            ),

            // Card Content
            Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'ORDER INFORMATION',
                    style: TextStyle(
                      color: goldColor,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.5,
                    ),
                  ),
                  const SizedBox(height: 15),

                  // Responsive information layout
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final isWide = constraints.maxWidth >= 520;
                      final spacing = 12.0;
                      final itemWidth =
                          isWide
                              ? (constraints.maxWidth - spacing) / 2
                              : constraints.maxWidth;

                      final items = [
                        _InfoItem(
                          'Fabric',
                          order['fabricName'],
                          Icons.checkroom_outlined,
                        ),
                        _InfoItem(
                          'Tailor',
                          order['tailorName'],
                          Icons.person_outline_rounded,
                        ),
                        _InfoItem(
                          'Color',
                          order['selectedColor'],
                          Icons.palette_outlined,
                        ),
                        _InfoItem(
                          'Fabric Type',
                          order['selectedFabricType'],
                          Icons.layers_outlined,
                        ),
                        _InfoItem(
                          'Texture',
                          order['selectedTexture'],
                          Icons.texture_rounded,
                        ),
                        _InfoItem(
                          'Phone',
                          order['phoneNumber'],
                          Icons.phone_outlined,
                        ),
                        _InfoItem(
                          'Delivery Address',
                          order['deliveryAddress'],
                          Icons.location_on_outlined,
                        ),
                      ];

                      return Wrap(
                        spacing: spacing,
                        runSpacing: spacing,
                        children:
                            items.map((item) {
                              final fullWidth =
                                  item.title == 'Delivery Address';

                              return SizedBox(
                                width:
                                    fullWidth || !isWide
                                        ? constraints.maxWidth
                                        : itemWidth,
                                child: _buildInfoTile(item),
                              );
                            }).toList(),
                      );
                    },
                  ),

                  const SizedBox(height: 20),

                  // Details Button
                  SizedBox(
                    width: double.infinity,
                    height: 49,
                    child: ElevatedButton(
                      onPressed: () {
                        _showOrderDetailsDialog(context, order);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: goldColor,
                        foregroundColor: backgroundColor,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.receipt_long_outlined, size: 19),
                          SizedBox(width: 9),
                          Text(
                            'View Order Details',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.3,
                            ),
                          ),
                          SizedBox(width: 7),
                          Icon(Icons.arrow_forward_rounded, size: 17),
                        ],
                      ),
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

  Widget _buildStatusBadge(String status) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: goldColor.withOpacity(0.10),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: goldColor.withOpacity(0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            height: 7,
            width: 7,
            decoration: const BoxDecoration(
              color: goldColor,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 7),
          Flexible(
            child: Text(
              status,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: goldColor,
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoTile(_InfoItem item) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: backgroundColor.withOpacity(0.55),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withOpacity(0.055)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(item.icon, color: goldColor, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  style: const TextStyle(
                    color: mutedColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  item.value,
                  style: const TextStyle(
                    color: ivoryColor,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    height: 1.4,
                  ),
                  softWrap: true,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showOrderDetailsDialog(
    BuildContext context,
    Map<String, dynamic> order,
  ) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: cardColor,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 24,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(23),
            side: BorderSide(color: goldColor.withOpacity(0.30)),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480, maxHeight: 650),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Container(
                        height: 43,
                        width: 43,
                        decoration: BoxDecoration(
                          color: goldColor.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: const Icon(
                          Icons.receipt_long_outlined,
                          color: goldColor,
                          size: 23,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text(
                          'Order Details',
                          style: TextStyle(
                            color: ivoryColor,
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(dialogContext),
                        icon: const Icon(
                          Icons.close_rounded,
                          color: mutedColor,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Divider(color: Colors.white.withOpacity(0.10)),
                  Flexible(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      child: Column(
                        children: [
                          _buildDialogInfoRow('Order ID', order['orderId']),
                          _buildDialogInfoRow('Fabric', order['fabricName']),
                          _buildDialogInfoRow('Tailor', order['tailorName']),
                          _buildDialogInfoRow(
                            'Delivery Address',
                            order['deliveryAddress'],
                          ),
                          _buildDialogInfoRow(
                            'Phone Number',
                            order['phoneNumber'],
                          ),
                          _buildDialogInfoRow('Color', order['selectedColor']),
                          _buildDialogInfoRow(
                            'Fabric Type',
                            order['selectedFabricType'],
                          ),
                          _buildDialogInfoRow(
                            'Texture',
                            order['selectedTexture'],
                          ),
                          _buildDialogInfoRow('Status', order['status']),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 15),
                  SizedBox(
                    width: double.infinity,
                    height: 47,
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(dialogContext),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: goldColor,
                        foregroundColor: backgroundColor,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(13),
                        ),
                      ),
                      child: const Text(
                        'Close',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildDialogInfoRow(String title, String value) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: Colors.white.withOpacity(0.055)),
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < 260) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: goldColor,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  value,
                  style: const TextStyle(
                    color: ivoryColor,
                    fontSize: 13,
                    height: 1.4,
                  ),
                  softWrap: true,
                ),
              ],
            );
          }

          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: constraints.maxWidth * 0.36,
                child: Text(
                  title,
                  style: const TextStyle(
                    color: goldColor,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  value,
                  style: const TextStyle(
                    color: ivoryColor,
                    fontSize: 13,
                    height: 1.4,
                  ),
                  softWrap: true,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _InfoItem {
  final String title;
  final String value;
  final IconData icon;

  const _InfoItem(this.title, this.value, this.icon);
}
