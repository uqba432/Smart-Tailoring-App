import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class UpdateStatusScreen extends StatefulWidget {
  const UpdateStatusScreen({super.key});

  @override
  State<UpdateStatusScreen> createState() => _UpdateStatusScreenState();
}

class _UpdateStatusScreenState extends State<UpdateStatusScreen> {
  static const Color midnight = Color(0xFF111827);
  static const Color champagne = Color(0xFFC6A56B);
  static const Color ivory = Color(0xFFF5F1E8);
  static const Color olive = Color(0xFF26352F);
  static const Color muted = Color(0xFF667085);

  final List<String> statuses = [
    'In Progress',
    'Ready for Delivery',
    'Delivered',
  ];

  final TextEditingController orderIdController = TextEditingController();

  String? selectedStatus;
  bool isUpdating = false;

  @override
  void dispose() {
    orderIdController.dispose();
    super.dispose();
  }

  // BACK TO TAILOR DASHBOARD
  void _goToDashboard() {
    Navigator.of(
      context,
    ).pushNamedAndRemoveUntil('/tailor_dashboard', (route) => false);
  }

  // SHOW MESSAGE
  void _showMessage(String message, {bool isError = false}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? const Color(0xFFB42318) : olive,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  // UPDATE ORDER STATUS
  Future<void> updateStatus() async {
    final orderId = orderIdController.text.trim();

    if (orderId.isEmpty || selectedStatus == null) {
      _showMessage('Please enter Order ID and select a status.', isError: true);
      return;
    }

    if (isUpdating) return;

    setState(() {
      isUpdating = true;
    });

    try {
      final snapshot =
          await FirebaseFirestore.instance
              .collection('orders')
              .where('orderId', isEqualTo: orderId)
              .limit(1)
              .get();

      if (!mounted) return;

      if (snapshot.docs.isEmpty) {
        _showMessage('Order ID not found.', isError: true);
        return;
      }

      await snapshot.docs.first.reference.update({'status': selectedStatus});

      if (!mounted) return;

      final updatedStatus = selectedStatus;

      orderIdController.clear();

      setState(() {
        selectedStatus = null;
      });

      _showMessage('Order $orderId status updated to $updatedStatus.');
    } catch (e) {
      if (!mounted) return;

      _showMessage('Error updating status: $e', isError: true);
    } finally {
      if (mounted) {
        setState(() {
          isUpdating = false;
        });
      }
    }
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
          'Update Order Status',
          style: TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(18),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 650),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeader(),
                  const SizedBox(height: 25),
                  _buildFormCard(),
                  const SizedBox(height: 22),
                  _buildInformationCard(),
                  const SizedBox(height: 25),
                  _buildFooter(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // HEADER
  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(23),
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
                  'Manage Order Progress',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  'Keep your customers updated at every step.',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.75),
                    fontSize: 12,
                    height: 1.5,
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
              Icons.track_changes_rounded,
              color: champagne,
              size: 32,
            ),
          ),
        ],
      ),
    );
  }

  // FORM CARD
  Widget _buildFormCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(23),
        border: Border.all(color: const Color(0xFFEAE4D8)),
        boxShadow: [
          BoxShadow(
            color: midnight.withValues(alpha: 0.06),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 43,
                height: 43,
                decoration: BoxDecoration(
                  color: champagne.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.edit_note_rounded,
                  color: olive,
                  size: 25,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Update Status',
                      style: TextStyle(
                        color: midnight,
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Enter order details below',
                      style: TextStyle(color: muted, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 27),

          _buildFieldLabel('ORDER ID'),
          const SizedBox(height: 10),

          TextField(
            controller: orderIdController,
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(
              hintText: 'Enter customer Order ID',
              hintStyle: const TextStyle(color: muted, fontSize: 13),
              prefixIcon: const Icon(
                Icons.confirmation_number_outlined,
                color: champagne,
              ),
              filled: true,
              fillColor: ivory.withValues(alpha: 0.65),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 17,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: Color(0xFFEAE4D8)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: champagne, width: 1.7),
              ),
            ),
          ),

          const SizedBox(height: 24),

          _buildFieldLabel('SELECT NEW STATUS'),
          const SizedBox(height: 10),

          DropdownButtonFormField<String>(
            value: selectedStatus,
            isExpanded: true,
            hint: const Text(
              'Choose order status',
              style: TextStyle(color: muted, fontSize: 13),
            ),
            icon: const Icon(
              Icons.keyboard_arrow_down_rounded,
              color: champagne,
            ),
            decoration: InputDecoration(
              prefixIcon: const Icon(
                Icons.assignment_turned_in_outlined,
                color: champagne,
              ),
              filled: true,
              fillColor: ivory.withValues(alpha: 0.65),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 14,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: Color(0xFFEAE4D8)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: champagne, width: 1.7),
              ),
            ),
            items:
                statuses.map((status) {
                  return DropdownMenuItem<String>(
                    value: status,
                    child: Text(
                      status,
                      style: const TextStyle(
                        color: midnight,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  );
                }).toList(),
            onChanged:
                isUpdating
                    ? null
                    : (value) {
                      setState(() {
                        selectedStatus = value;
                      });
                    },
          ),

          const SizedBox(height: 30),

          SizedBox(
            width: double.infinity,
            height: 54,
            child: ElevatedButton(
              onPressed: isUpdating ? null : updateStatus,
              style: ElevatedButton.styleFrom(
                backgroundColor: midnight,
                disabledBackgroundColor: midnight.withValues(alpha: 0.5),
                foregroundColor: champagne,
                elevation: 3,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
              ),
              child:
                  isUpdating
                      ? const SizedBox(
                        width: 23,
                        height: 23,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: champagne,
                        ),
                      )
                      : const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.update_rounded, size: 21),
                          SizedBox(width: 10),
                          Text(
                            'UPDATE ORDER STATUS',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.7,
                            ),
                          ),
                        ],
                      ),
            ),
          ),
        ],
      ),
    );
  }

  // FIELD LABEL
  Widget _buildFieldLabel(String label) {
    return Text(
      label,
      style: const TextStyle(
        color: olive,
        fontSize: 11,
        fontWeight: FontWeight.bold,
        letterSpacing: 1,
      ),
    );
  }

  // INFORMATION CARD
  Widget _buildInformationCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(19),
      decoration: BoxDecoration(
        color: olive.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: olive.withValues(alpha: 0.15)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.info_outline_rounded, color: olive, size: 20),
              SizedBox(width: 9),
              Text(
                'ORDER STATUS GUIDE',
                style: TextStyle(
                  color: olive,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.7,
                ),
              ),
            ],
          ),
          const SizedBox(height: 15),
          _buildStatusGuide(
            'In Progress',
            'Order is currently being prepared.',
            Icons.work_outline_rounded,
          ),
          const SizedBox(height: 12),
          _buildStatusGuide(
            'Ready for Delivery',
            'Order is ready to be delivered.',
            Icons.local_shipping_outlined,
          ),
          const SizedBox(height: 12),
          _buildStatusGuide(
            'Delivered',
            'Order has been successfully delivered.',
            Icons.check_circle_outline_rounded,
          ),
        ],
      ),
    );
  }

  // STATUS GUIDE ITEM
  Widget _buildStatusGuide(String title, String description, IconData icon) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: champagne, size: 20),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: midnight,
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                description,
                style: const TextStyle(color: muted, fontSize: 11, height: 1.4),
              ),
            ],
          ),
        ),
      ],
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
