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
  late Stream<User?> _authStateChanges;

  @override
  void initState() {
    super.initState();
    _authStateChanges = FirebaseAuth.instance.authStateChanges();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'My Appointments',
          style: TextStyle(color: Colors.black),
        ),
        backgroundColor: Colors.cyan,
      ),
      body: StreamBuilder<User?>(
        stream: _authStateChanges,
        builder: (context, authSnapshot) {
          if (authSnapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!authSnapshot.hasData || authSnapshot.data == null) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(20.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.person_off, size: 50, color: Colors.grey),
                    SizedBox(height: 10),
                    Text(
                      'Please log in to view your appointments.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 18, color: Colors.grey),
                    ),
                  ],
                ),
              ),
            );
          }

          final User currentUser = authSnapshot.data!;
          final String customerUid = currentUser.uid;

          return StreamBuilder<QuerySnapshot>(
            stream:
                FirebaseFirestore.instance
                    .collection('appointments')
                    .where('customerUid', isEqualTo: customerUid)
                    .orderBy('dateTime', descending: true)
                    .snapshots(),
            builder: (context, firestoreSnapshot) {
              if (firestoreSnapshot.connectionState ==
                  ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (firestoreSnapshot.hasError) {
                return Center(child: Text('Error: ${firestoreSnapshot.error}'));
              }
              if (!firestoreSnapshot.hasData ||
                  firestoreSnapshot.data!.docs.isEmpty) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(20.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.calendar_today,
                          size: 50,
                          color: Colors.grey,
                        ),
                        SizedBox(height: 10),
                        Text(
                          'No appointments found for your account.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 18, color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                );
              }

              return ListView.builder(
                itemCount: firestoreSnapshot.data!.docs.length,
                itemBuilder: (context, index) {
                  final appointmentData =
                      firestoreSnapshot.data!.docs[index].data()
                          as Map<String, dynamic>;

                  final String status = appointmentData['status'] ?? 'N/A';
                  final String tailorName =
                      appointmentData['tailorName'] ?? 'N/A';
                  final Timestamp? dateTimeStamp = appointmentData['dateTime'];
                  final String serviceType =
                      appointmentData['serviceType'] ?? 'N/A';

                  String formattedDateTime = 'N/A';
                  if (dateTimeStamp != null) {
                    final DateTime dateTime = dateTimeStamp.toDate().toLocal();
                    formattedDateTime =
                        "${dateTime.day}/${dateTime.month}/${dateTime.year} ${dateTime.hour}:${dateTime.minute.toString().padLeft(2, '0')}";
                  }

                  Color statusColor;
                  switch (status.toLowerCase()) {
                    case 'accepted':
                      statusColor = Colors.yellow[600]!;
                      break;
                    case 'pending':
                      statusColor = Colors.orange[400]!;
                      break;
                    case 'declined': // Changed from 'rejected' to 'declined'
                      statusColor = Colors.red[800]!;
                      break;
                    default:
                      statusColor = Colors.grey[700]!;
                  }

                  return Align(
                    alignment: Alignment.center,
                    child: Card(
                      color: Colors.cyan,
                      margin: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      elevation: 4,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  Icons.info_outline,
                                  size: 16,
                                  color: Colors.white70,
                                ),
                                const SizedBox(width: 5),
                                const Text(
                                  'Status: ',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                                Expanded(
                                  child: Text(
                                    status.toUpperCase(),
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      color: statusColor,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                const Icon(
                                  Icons.person,
                                  size: 16,
                                  color: Colors.white70,
                                ),
                                const SizedBox(width: 5),
                                const Text(
                                  'Tailor: ',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                                Expanded(
                                  child: Text(
                                    tailorName,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      color: Colors.white,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                const Icon(
                                  Icons.calendar_today,
                                  size: 16,
                                  color: Colors.white70,
                                ),
                                const SizedBox(width: 5),
                                const Text(
                                  'Date & Time: ',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                                Expanded(
                                  child: Text(
                                    formattedDateTime,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      color: Colors.white,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(
                                  Icons.content_cut,
                                  size: 16,
                                  color: Colors.white70,
                                ),
                                const SizedBox(width: 5),
                                const Text(
                                  'Service Type: ',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                                Expanded(
                                  child: Text(
                                    serviceType.toUpperCase(),
                                    style: const TextStyle(
                                      fontSize: 14,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
