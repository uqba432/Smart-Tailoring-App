import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';

class AppointmentsScreen extends StatefulWidget {
  const AppointmentsScreen({super.key});

  @override
  State<AppointmentsScreen> createState() => _AppointmentsScreenState();
}

class _AppointmentsScreenState extends State<AppointmentsScreen> {
  static const Color midnight = Color(0xFF111827);
  static const Color champagne = Color(0xFFC6A56B);
  static const Color ivory = Color(0xFFF5F1E8);
  static const Color olive = Color(0xFF26352F);
  static const Color muted = Color(0xFF667085);

  final FirebaseAuth _auth = FirebaseAuth.instance;

  String? tailorUid;
  String? updatingAppointmentId;

  @override
  void initState() {
    super.initState();
    tailorUid = _auth.currentUser?.uid;
  }

  // BACK TO TAILOR DASHBOARD
  void _goBack() {
    if (!mounted) return;

    final navigator = Navigator.of(context);

    if (navigator.canPop()) {
      navigator.pop();
    } else {
      navigator.pushNamedAndRemoveUntil('/tailor_dashboard', (route) => false);
    }
  }

  // FIRESTORE APPOINTMENTS STREAM
  Stream<QuerySnapshot<Map<String, dynamic>>> _appointmentsStream() {
    return FirebaseFirestore.instance
        .collection('appointments')
        .where('tailorUid', isEqualTo: tailorUid)
        .snapshots();
  }

  // SORT APPOINTMENTS BY DATE
  List<QueryDocumentSnapshot<Map<String, dynamic>>> _sortAppointments(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    final sortedDocs = [...docs];

    sortedDocs.sort((a, b) {
      final aDate = a.data()['dateTime'];
      final bDate = b.data()['dateTime'];

      DateTime? dateA;
      DateTime? dateB;

      if (aDate is Timestamp) {
        dateA = aDate.toDate();
      } else if (aDate is DateTime) {
        dateA = aDate;
      }

      if (bDate is Timestamp) {
        dateB = bDate.toDate();
      } else if (bDate is DateTime) {
        dateB = bDate;
      }

      if (dateA == null && dateB == null) return 0;
      if (dateA == null) return 1;
      if (dateB == null) return -1;

      return dateB.compareTo(dateA);
    });

    return sortedDocs;
  }

  // UPDATE APPOINTMENT STATUS
  Future<void> _updateStatus(String docId, String status) async {
    if (updatingAppointmentId != null) return;

    setState(() {
      updatingAppointmentId = docId;
    });

    try {
      await FirebaseFirestore.instance
          .collection('appointments')
          .doc(docId)
          .update({'status': status});

      if (!mounted) return;

      _showMessage('Appointment marked as $status');
    } catch (e) {
      if (!mounted) return;

      _showMessage('Could not update appointment: $e', isError: true);
    } finally {
      if (mounted) {
        setState(() {
          updatingAppointmentId = null;
        });
      }
    }
  }

  // SNACKBAR
  void _showMessage(String message, {bool isError = false}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red.shade700 : olive,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ivory,

      // APP BAR WITH BACK BUTTON
      appBar: AppBar(
        backgroundColor: midnight,
        elevation: 0,
        automaticallyImplyLeading: false,
        leading: IconButton(
          onPressed: _goBack,
          tooltip: 'Back to Dashboard',
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: champagne),
        ),
        title: const Text(
          'Appointments',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 19,
          ),
        ),
      ),

      body: SafeArea(
        child:
            tailorUid == null
                ? _buildNotLoggedIn()
                : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: _appointmentsStream(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return _buildLoading();
                    }

                    if (snapshot.hasError) {
                      return _buildError(snapshot.error.toString());
                    }

                    final documents = snapshot.data?.docs ?? [];

                    if (documents.isEmpty) {
                      return _buildEmpty();
                    }

                    final appointments = _sortAppointments(documents);

                    return RefreshIndicator(
                      color: champagne,
                      onRefresh: () async {
                        try {
                          await FirebaseFirestore.instance
                              .collection('appointments')
                              .where('tailorUid', isEqualTo: tailorUid)
                              .get();
                        } catch (e) {
                          if (mounted) {
                            _showMessage('Refresh failed: $e', isError: true);
                          }
                        }
                      },
                      child: SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.all(18),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 750),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildHeader(appointments.length),
                                const SizedBox(height: 22),

                                ...appointments.map((doc) {
                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 16),
                                    child: _buildAppointmentCard(
                                      doc.id,
                                      doc.data(),
                                    ),
                                  );
                                }),

                                const SizedBox(height: 12),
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
  Widget _buildHeader(int totalAppointments) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(23),
      decoration: BoxDecoration(
        color: midnight,
        borderRadius: BorderRadius.circular(23),
        border: Border.all(color: champagne.withOpacity(0.65)),
        boxShadow: [
          BoxShadow(
            color: midnight.withOpacity(0.10),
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
                  'Manage Appointments',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  '$totalAppointments total appointments',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.75),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Container(
            width: 59,
            height: 59,
            decoration: BoxDecoration(
              color: champagne.withOpacity(0.14),
              borderRadius: BorderRadius.circular(17),
              border: Border.all(color: champagne),
            ),
            child: const Icon(
              Icons.calendar_month_rounded,
              color: champagne,
              size: 30,
            ),
          ),
        ],
      ),
    );
  }

  // APPOINTMENT CARD
  Widget _buildAppointmentCard(String docId, Map<String, dynamic> data) {
    final name = data['name']?.toString() ?? 'Unknown Customer';

    final phone = data['phone']?.toString() ?? 'Not provided';

    final service = data['serviceType']?.toString() ?? 'Not specified';

    final status = data['status']?.toString().toLowerCase() ?? 'pending';

    String formattedDate = 'Date not available';

    if (data['dateTime'] is Timestamp) {
      formattedDate = DateFormat(
        'dd-MM-yyyy hh:mm a',
      ).format((data['dateTime'] as Timestamp).toDate());
    } else if (data['dateTime'] is DateTime) {
      formattedDate = DateFormat(
        'dd-MM-yyyy hh:mm a',
      ).format(data['dateTime'] as DateTime);
    }

    final isPending = status.isEmpty || status == 'pending';

    final isAccepted = status == 'accepted';

    final isUpdating = updatingAppointmentId == docId;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(19),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(21),
        border: Border.all(color: const Color(0xFFEAE4D8)),
        boxShadow: [
          BoxShadow(
            color: midnight.withOpacity(0.055),
            blurRadius: 13,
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
                width: 47,
                height: 47,
                decoration: BoxDecoration(
                  color: champagne.withOpacity(0.16),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.person_rounded, color: olive, size: 26),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: midnight,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Customer Appointment',
                      style: TextStyle(color: muted, fontSize: 11),
                    ),
                  ],
                ),
              ),
              _buildStatusBadge(status),
            ],
          ),

          const SizedBox(height: 19),

          const Divider(color: Color(0xFFEAE4D8), height: 1),

          const SizedBox(height: 17),

          _buildDetail(Icons.phone_outlined, 'Phone Number', phone),

          const SizedBox(height: 14),

          _buildDetail(
            Icons.calendar_today_outlined,
            'Appointment Date',
            formattedDate,
          ),

          const SizedBox(height: 14),

          _buildDetail(Icons.content_cut_rounded, 'Service Type', service),

          const SizedBox(height: 19),

          if (isPending) ...[
            if (isUpdating)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(12),
                  child: CircularProgressIndicator(color: champagne),
                ),
              )
            else
              Row(
                children: [
                  Expanded(
                    child: _buildActionButton(
                      title: 'Accept',
                      icon: Icons.check_circle_outline,
                      color: olive,
                      onPressed: () {
                        _updateStatus(docId, 'accepted');
                      },
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: _buildActionButton(
                      title: 'Decline',
                      icon: Icons.cancel_outlined,
                      color: const Color(0xFFB42318),
                      onPressed: () {
                        _updateStatus(docId, 'declined');
                      },
                    ),
                  ),
                ],
              ),
          ] else
            _buildFinalStatus(status, isAccepted),
        ],
      ),
    );
  }

  // DETAIL ROW
  Widget _buildDetail(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: ivory,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: champagne, size: 18),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  color: muted,
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: const TextStyle(
                  color: midnight,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // STATUS BADGE
  Widget _buildStatusBadge(String status) {
    Color color;

    switch (status) {
      case 'accepted':
        color = olive;
        break;
      case 'declined':
        color = const Color(0xFFB42318);
        break;
      default:
        color = const Color(0xFFB7791F);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: color.withOpacity(0.09),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      child: Text(
        status.toUpperCase(),
        style: TextStyle(
          color: color,
          fontSize: 9,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  // ACTION BUTTON
  Widget _buildActionButton({
    required String title,
    required IconData icon,
    required Color color,
    required VoidCallback onPressed,
  }) {
    return SizedBox(
      height: 46,
      child: ElevatedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, size: 17),
        label: Text(
          title,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }

  // FINAL STATUS
  Widget _buildFinalStatus(String status, bool isAccepted) {
    final color =
        isAccepted
            ? olive
            : status == 'declined'
            ? const Color(0xFFB42318)
            : muted;

    final label = status.isEmpty ? 'UNKNOWN' : status.toUpperCase();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: color.withOpacity(0.07),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.18)),
      ),
      child: Row(
        children: [
          Icon(
            isAccepted
                ? Icons.check_circle_rounded
                : Icons.info_outline_rounded,
            color: color,
            size: 20,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              'Appointment $label',
              style: TextStyle(
                color: color,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // LOADING
  Widget _buildLoading() {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(color: champagne, strokeWidth: 3),
          SizedBox(height: 16),
          Text(
            'Loading appointments...',
            style: TextStyle(color: muted, fontSize: 13),
          ),
        ],
      ),
    );
  }

  // EMPTY STATE
  Widget _buildEmpty() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(25),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 95,
              height: 95,
              decoration: BoxDecoration(
                color: champagne.withOpacity(0.15),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.calendar_month_outlined,
                color: olive,
                size: 48,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'No Appointments Yet',
              style: TextStyle(
                color: midnight,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 9),
            const Text(
              'Incoming customer appointments will appear here.',
              textAlign: TextAlign.center,
              style: TextStyle(color: muted, fontSize: 13, height: 1.5),
            ),
          ],
        ),
      ),
    );
  }

  // ERROR
  Widget _buildError(String message) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(25),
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
              'Appointments Could Not Load',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: midnight,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Firebase returned this error:',
              style: TextStyle(color: muted, fontSize: 12),
            ),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFEAE4D8)),
              ),
              child: SelectableText(
                message,
                style: const TextStyle(color: Color(0xFFB42318), fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // NOT LOGGED IN
  Widget _buildNotLoggedIn() {
    return const Center(
      child: Text(
        'Tailor not logged in',
        style: TextStyle(color: muted, fontSize: 15),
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
