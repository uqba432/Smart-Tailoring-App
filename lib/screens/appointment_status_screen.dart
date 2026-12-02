import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class AppointmentStatusScreen extends StatefulWidget {
  const AppointmentStatusScreen({super.key});

  @override
  State<AppointmentStatusScreen> createState() =>
      _AppointmentStatusScreenState();
}

class _AppointmentStatusScreenState extends State<AppointmentStatusScreen> {
  static const Color midnight = Color(0xFF111827);
  static const Color darkCard = Color(0xFF1F2937);
  static const Color champagne = Color(0xFFC6A56B);
  static const Color ivory = Color(0xFFF5F1E8);

  late final Stream<User?> _authStateChanges;

  @override
  void initState() {
    super.initState();
    _authStateChanges = FirebaseAuth.instance.authStateChanges();
  }

  String _getValue(dynamic value, [String fallback = 'N/A']) {
    if (value == null || value.toString().trim().isEmpty) {
      return fallback;
    }
    return value.toString();
  }

  DateTime? _getAppointmentDate(dynamic value) {
    if (value is Timestamp) {
      return value.toDate().toLocal();
    }
    if (value is DateTime) {
      return value.toLocal();
    }
    return null;
  }

  String _formatDateTime(dynamic value) {
    final dateTime = _getAppointmentDate(value);

    if (dateTime == null) return 'N/A';

    final day = dateTime.day.toString().padLeft(2, '0');
    final month = dateTime.month.toString().padLeft(2, '0');
    final year = dateTime.year;

    final hour = dateTime.hour.toString().padLeft(2, '0');
    final minute = dateTime.minute.toString().padLeft(2, '0');

    return '$day/$month/$year  $hour:$minute';
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase().trim()) {
      case 'accepted':
        return const Color(0xFF75C99A);
      case 'pending':
        return const Color(0xFFE7B95B);
      case 'declined':
        return const Color(0xFFE58B8B);
      default:
        return Colors.white70;
    }
  }

  IconData _getStatusIcon(String status) {
    switch (status.toLowerCase().trim()) {
      case 'accepted':
        return Icons.check_circle_outline_rounded;
      case 'pending':
        return Icons.hourglass_empty_rounded;
      case 'declined':
        return Icons.cancel_outlined;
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
        centerTitle: true,
        iconTheme: const IconThemeData(color: champagne),
        title: const Text(
          'My Appointments',
          style: TextStyle(
            color: ivory,
            fontSize: 21,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.4,
          ),
        ),
      ),
      body: StreamBuilder<User?>(
        stream: _authStateChanges,
        builder: (context, authSnapshot) {
          if (authSnapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: champagne),
            );
          }

          if (authSnapshot.hasError) {
            debugPrint('Appointment Auth Error: ${authSnapshot.error}');

            return _messageView(
              icon: Icons.error_outline,
              title: 'Authentication Error',
              message: 'Unable to verify your account. Please try again.',
            );
          }

          final currentUser = authSnapshot.data;

          if (currentUser == null) {
            return _messageView(
              icon: Icons.person_off_outlined,
              title: 'Login Required',
              message: 'Please log in to view your appointments.',
            );
          }

          return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream:
                FirebaseFirestore.instance
                    .collection('appointments')
                    .where('customerUid', isEqualTo: currentUser.uid)
                    .orderBy('dateTime', descending: true)
                    .snapshots(),
            builder: (context, firestoreSnapshot) {
              if (firestoreSnapshot.connectionState ==
                  ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(color: champagne),
                );
              }

              if (firestoreSnapshot.hasError) {
                debugPrint(
                  'Appointment Firestore Error: ${firestoreSnapshot.error}',
                );

                return _messageView(
                  icon: Icons.cloud_off_outlined,
                  title: 'Unable to Load Appointments',
                  message:
                      'Something went wrong while loading your appointments. Please try again.',
                );
              }

              if (!firestoreSnapshot.hasData ||
                  firestoreSnapshot.data!.docs.isEmpty) {
                return _messageView(
                  icon: Icons.calendar_month_outlined,
                  title: 'No Appointments Found',
                  message: 'Your booked appointments will appear here.',
                );
              }

              final appointments = firestoreSnapshot.data!.docs;

              return LayoutBuilder(
                builder: (context, constraints) {
                  final horizontalPadding =
                      constraints.maxWidth > 900 ? 40.0 : 16.0;

                  return ListView.builder(
                    padding: EdgeInsets.symmetric(
                      horizontal: horizontalPadding,
                      vertical: 20,
                    ),
                    itemCount: appointments.length,
                    itemBuilder: (context, index) {
                      final appointmentData = appointments[index].data();

                      return Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 760),
                          child: _appointmentCard(appointmentData),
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

  Widget _appointmentCard(Map<String, dynamic> data) {
    final status = _getValue(data['status']);
    final tailorName = _getValue(data['tailorName']);
    final serviceType = _getValue(data['serviceType']);
    final formattedDateTime = _formatDateTime(data['dateTime']);

    final statusColor = _getStatusColor(status);

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 18),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: darkCard,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: champagne.withOpacity(0.55), width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.20),
            blurRadius: 14,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Appointment heading
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: champagne.withOpacity(0.13),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.calendar_month_rounded,
                  color: champagne,
                  size: 26,
                ),
              ),
              const SizedBox(width: 13),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'APPOINTMENT DETAILS',
                      style: TextStyle(
                        color: champagne,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.4,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Your Booking',
                      style: TextStyle(
                        color: ivory,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          // Appointment status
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
                Icon(_getStatusIcon(status), color: statusColor, size: 21),
                const SizedBox(width: 10),
                const Text(
                  'Appointment Status',
                  style: TextStyle(
                    color: ivory,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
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

          const SizedBox(height: 22),

          const Text(
            'BOOKING INFORMATION',
            style: TextStyle(
              color: champagne,
              fontSize: 12,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
            ),
          ),

          const SizedBox(height: 15),

          _detailRow(Icons.person_outline_rounded, 'Tailor', tailorName),

          _detailRow(
            Icons.calendar_today_outlined,
            'Date & Time',
            formattedDateTime,
          ),

          _detailRow(Icons.content_cut_rounded, 'Service Type', serviceType),
        ],
      ),
    );
  }

  Widget _detailRow(IconData icon, String title, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: champagne, size: 20),
          const SizedBox(width: 12),
          SizedBox(
            width: 115,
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
              child: Icon(icon, color: champagne, size: 43),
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
            const SizedBox(height: 10),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 14,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
