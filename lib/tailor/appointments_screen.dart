import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';

class AppointmentsScreen extends StatefulWidget {
  const AppointmentsScreen({super.key});

  @override
  _AppointmentsScreenState createState() => _AppointmentsScreenState();
}

class _AppointmentsScreenState extends State<AppointmentsScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  String? tailorUid;

  @override
  void initState() {
    super.initState();
    tailorUid = _auth.currentUser?.uid;
  }

  void _updateStatus(String docId, String status) async {
    await FirebaseFirestore.instance
        .collection('appointments')
        .doc(docId)
        .update({'status': status});
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('Appointment marked as $status')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Align(
          alignment: Alignment.centerLeft,
          child: Text('Appointments', style: TextStyle(color: Colors.black)),
        ),
        backgroundColor: Colors.cyan,
        iconTheme: IconThemeData(color: Colors.black),
        elevation: 1,
      ),
      backgroundColor: Colors.white,
      body:
          tailorUid == null
              ? Center(child: Text("Tailor not logged in"))
              : StreamBuilder<QuerySnapshot>(
                stream:
                    FirebaseFirestore.instance
                        .collection('appointments')
                        .where('tailorUid', isEqualTo: tailorUid)
                        .orderBy('dateTime', descending: true)
                        .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return Center(child: CircularProgressIndicator());
                  }

                  final appointments = snapshot.data?.docs ?? [];

                  if (appointments.isEmpty) {
                    return Center(child: Text("No incoming appointments"));
                  }

                  return ListView.builder(
                    itemCount: appointments.length,
                    itemBuilder: (context, index) {
                      final doc = appointments[index];
                      final data = doc.data() as Map<String, dynamic>;

                      String formattedDate = DateFormat(
                        'dd-MM-yyyy hh:mm a',
                      ).format((data['dateTime'] as Timestamp).toDate());

                      return Container(
                        margin: EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black12,
                              blurRadius: 8,
                              offset: Offset(0, 3),
                            ),
                          ],
                          border: Border.all(color: Colors.cyan.shade100),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Customer: ${data['name']}',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                              SizedBox(height: 4),
                              Text('Phone: ${data['phone']}'),
                              Text('Time: $formattedDate'),
                              Text('Service: ${data['serviceType']}'),
                              SizedBox(height: 8),
                              if (data['status'] == null ||
                                  data['status'] == 'pending') ...[
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    ElevatedButton(
                                      onPressed: () {
                                        _updateStatus(doc.id, 'accepted');
                                      },
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.green,
                                      ),
                                      child: Text('Accept'),
                                    ),
                                    SizedBox(width: 8),
                                    ElevatedButton(
                                      onPressed: () {
                                        _updateStatus(doc.id, 'declined');
                                      },
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.red,
                                      ),
                                      child: Text('Decline'),
                                    ),
                                  ],
                                ),
                              ] else ...[
                                Text(
                                  'Status: ${data['status']}',
                                  style: TextStyle(
                                    color:
                                        data['status'] == 'accepted'
                                            ? Colors.green
                                            : Colors.red,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
    );
  }
}
