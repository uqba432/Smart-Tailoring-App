import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'dart:async'; // Import for StreamSubscription

class AppointmentBookingScreen extends StatefulWidget {
  const AppointmentBookingScreen({super.key});

  @override
  _AppointmentBookingScreenState createState() =>
      _AppointmentBookingScreenState();
}

class _AppointmentBookingScreenState extends State<AppointmentBookingScreen> {
  final _formKey = GlobalKey<FormState>();

  final nameController = TextEditingController();
  final phoneController = TextEditingController();
  final serviceTypeController = TextEditingController();

  DateTime? selectedDateTime;
  String? selectedTailorName;
  String? selectedTailorUid;

  List<Map<String, String>> tailorList = [];

  // New variable to track pending appointment
  bool _hasPendingAppointment = false;
  // Store the ID of the pending appointment to listen for its specific status changes
  String? _pendingAppointmentDocId;

  // Stream subscriptions to listen for real-time updates
  StreamSubscription<QuerySnapshot>?
  _pendingAppointmentQuerySubscription; // For the initial query for pending appointments
  StreamSubscription<DocumentSnapshot>?
  _singleAppointmentStatusSubscription; // For listening to a specific pending appointment's status

  @override
  void initState() {
    super.initState();
    _fetchTailors();
    _setupAppointmentStatusListener();
  }

  @override
  void dispose() {
    _pendingAppointmentQuerySubscription
        ?.cancel(); // Cancel the initial query subscription
    _singleAppointmentStatusSubscription
        ?.cancel(); // Cancel the specific document subscription
    nameController.dispose();
    phoneController.dispose();
    serviceTypeController.dispose();
    super.dispose();
  }

  // Set up a real-time listener for the customer's appointments
  void _setupAppointmentStatusListener() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      // If no user is logged in, there's nothing to listen to
      setState(() {
        _hasPendingAppointment = false;
      });
      return;
    }

    // Cancel any existing query subscription before creating a new one
    _pendingAppointmentQuerySubscription?.cancel();

    // Query for pending appointments by the current user
    _pendingAppointmentQuerySubscription = FirebaseFirestore.instance
        .collection('appointments')
        .where('customerUid', isEqualTo: user.uid)
        .where('status', isEqualTo: 'pending')
        .limit(1) // Listen for only one pending appointment at a time
        .snapshots()
        .listen(
          (querySnapshot) {
            // Cancel previous single appointment listener if it exists
            _singleAppointmentStatusSubscription?.cancel();

            if (querySnapshot.docs.isNotEmpty) {
              // If a pending appointment exists, set the flag and store its ID
              setState(() {
                _hasPendingAppointment = true;
                _pendingAppointmentDocId = querySnapshot.docs.first.id;
              });

              // Now, set up a listener specifically for this pending appointment's status
              _singleAppointmentStatusSubscription = FirebaseFirestore.instance
                  .collection('appointments')
                  .doc(_pendingAppointmentDocId)
                  .snapshots()
                  .listen((DocumentSnapshot docSnapshot) {
                    if (docSnapshot.exists) {
                      final data = docSnapshot.data() as Map<String, dynamic>;
                      final String currentStatus = data['status'] ?? 'pending';

                      if (currentStatus != 'pending' && mounted) {
                        // Check if widget is still mounted
                        // Status has changed (accepted or declined)
                        setState(() {
                          _hasPendingAppointment = false; // Allow new bookings
                          _pendingAppointmentDocId =
                              null; // Clear the pending ID
                        });

                        // Show the popup message
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          showDialog(
                            context: context,
                            builder: (BuildContext context) {
                              return AlertDialog(
                                title: Text("Appointment Update"),
                                content: Text(
                                  currentStatus == 'accepted'
                                      ? "Your appointment has been accepted."
                                      : "Your appointment was declined. Please try booking again.",
                                ),
                                actions: <Widget>[
                                  TextButton(
                                    child: Text("OK"),
                                    onPressed: () {
                                      Navigator.of(
                                        context,
                                      ).pop(); // Close the dialog
                                      // You might want to update the status to reflect the change,
                                      // or move it to an 'history' collection here if not already done by tailor.
                                      // For simplicity, we'll just ensure the status is set to the final state.
                                      FirebaseFirestore.instance
                                          .collection('appointments')
                                          .doc(docSnapshot.id)
                                          .update({'status': currentStatus});
                                    },
                                  ),
                                ],
                              );
                            },
                          );
                        });

                        // Cancel the specific appointment status listener after showing the popup
                        _singleAppointmentStatusSubscription?.cancel();
                        // Re-evaluate pending status from the main query if there are other pending appointments (though limit(1) prevents this for now)
                        _setupAppointmentStatusListener();
                      }
                    } else {
                      // Appointment document no longer exists (e.g., deleted by tailor)
                      if (mounted) {
                        setState(() {
                          _hasPendingAppointment = false;
                          _pendingAppointmentDocId = null;
                        });
                      }
                      _singleAppointmentStatusSubscription
                          ?.cancel(); // Cancel if document disappeared
                      _setupAppointmentStatusListener(); // Re-evaluate if any other pending appointments exist
                    }
                  });
            } else {
              // No pending appointments found for this user in the initial query
              if (mounted) {
                setState(() {
                  _hasPendingAppointment = false;
                  _pendingAppointmentDocId = null;
                });
              }
              // Ensure both subscriptions are cancelled if no pending appointment is found
              _singleAppointmentStatusSubscription?.cancel();
            }
          },
          onError: (error) {
            print("Error listening to pending appointments query: $error");
          },
        );
  }

  Future<void> _fetchTailors() async {
    try {
      QuerySnapshot snapshot =
          await FirebaseFirestore.instance.collection('tailors').get();

      List<Map<String, String>> fetchedTailors =
          snapshot.docs.map((doc) {
            final data = doc.data() as Map<String, dynamic>;
            return {
              'name': (data['name'] ?? 'No Name').toString(),
              'uid': doc.id,
            };
          }).toList();

      setState(() {
        tailorList = fetchedTailors;
      });
    } catch (e) {
      print('Error fetching tailors: $e');
    }
  }

  Future<void> _selectDateTime(BuildContext context) async {
    final DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(Duration(days: 365)),
    );

    if (pickedDate != null) {
      final TimeOfDay? pickedTime = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.now(),
      );

      if (pickedTime != null) {
        setState(() {
          selectedDateTime = DateTime(
            pickedDate.year,
            pickedDate.month,
            pickedDate.day,
            pickedTime.hour,
            pickedTime.minute,
          );
        });
      }
    }
  }

  bool isValidPakistaniNumber(String number) {
    final pattern = RegExp(r'^(03[0-9]{9})$');
    return pattern.hasMatch(number);
  }

  Future<void> _submitAppointment() async {
    if (!_formKey.currentState!.validate() ||
        selectedDateTime == null ||
        selectedTailorUid == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Please fill all fields properly.")),
      );
      return;
    }

    // Prevent submission if there's a pending appointment
    if (_hasPendingAppointment) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            "You have a pending appointment. Please wait for the tailor's response.",
          ),
        ),
      );
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("You must be logged in to book an appointment."),
        ),
      );
      return;
    }

    try {
      final newAppointmentRef = await FirebaseFirestore.instance
          .collection('appointments')
          .add({
            'name': nameController.text.trim(),
            'phone': phoneController.text.trim(),
            'serviceType': serviceTypeController.text.trim(),
            'dateTime': selectedDateTime,
            'tailorName': selectedTailorName,
            'tailorUid': selectedTailorUid,
            'customerUid': user.uid,
            'customerEmail': user.email,
            'status': 'pending', // Add a status field
            'createdAt': FieldValue.serverTimestamp(),
          });

      // Show the popup message after successful submission
      showDialog(
        context: context,
        barrierDismissible: false, // User must tap OK to dismiss
        builder: (BuildContext context) {
          return AlertDialog(
            title: Text("Appointment Submitted"),
            content: Text(
              "Your appointment has been submitted successfully. You can check the Status from Appointment Status.",
            ),
            actions: <Widget>[
              TextButton(
                child: Text("OK"),
                onPressed: () {
                  Navigator.of(context).pop(); // Close the dialog
                },
              ),
            ],
          );
        },
      );

      // Clear fields and set pending flag
      nameController.clear();
      phoneController.clear();
      serviceTypeController.clear();
      setState(() {
        selectedDateTime = null;
        selectedTailorName = null;
        selectedTailorUid = null;
        _hasPendingAppointment = true; // Set flag to true after submission
        _pendingAppointmentDocId =
            newAppointmentRef.id; // Store the ID of the new pending appointment
      });

      // Re-initialize the listener to track the newly created pending appointment
      _setupAppointmentStatusListener();
    } catch (e) {
      print('Error saving appointment: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error submitting appointment. Try again.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final formattedDateTime =
        selectedDateTime != null
            ? DateFormat('dd MMM – hh:mm a').format(selectedDateTime!)
            : 'Select date & time';

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.cyan,
        title: Text("Book Appointment"),
      ),
      body: Container(
        color: Colors.white,
        padding: EdgeInsets.all(24),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                Icon(
                  Icons.calendar_today,
                  size: 60,
                  color: Colors.cyan.shade700,
                ),
                SizedBox(height: 20),
                Text(
                  "Book your appointment here.",
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Colors.cyan.shade700,
                  ),
                ),
                SizedBox(height: 30),
                TextFormField(
                  controller: nameController,
                  decoration: InputDecoration(
                    labelText: "Name",
                    labelStyle: TextStyle(
                      fontSize: 16,
                      color: Colors.cyan.shade900,
                    ),
                    filled: true,
                    fillColor: Colors.cyan.shade50,
                    contentPadding: EdgeInsets.symmetric(
                      vertical: 16,
                      horizontal: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(
                        color: Colors.cyan.shade700,
                        width: 2,
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(
                        color: Colors.cyan.shade300,
                        width: 1.5,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(
                        color: Colors.cyan.shade700,
                        width: 2,
                      ),
                    ),
                  ),
                  style: TextStyle(fontSize: 18, color: Colors.black87),
                  validator:
                      (value) =>
                          value == null || value.trim().isEmpty
                              ? "Please enter your name"
                              : null,
                ),
                SizedBox(height: 15),
                TextFormField(
                  controller: phoneController,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    labelText: "Phone (e.g. 03XXXXXXXXX)",
                    labelStyle: TextStyle(
                      fontSize: 16,
                      color: Colors.cyan.shade900,
                    ),
                    filled: true,
                    fillColor: Colors.cyan.shade50,
                    contentPadding: EdgeInsets.symmetric(
                      vertical: 16,
                      horizontal: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(
                        color: Colors.cyan.shade700,
                        width: 2,
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(
                        color: Colors.cyan.shade300,
                        width: 1.5,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(
                        color: Colors.cyan.shade700,
                        width: 2,
                      ),
                    ),
                  ),
                  style: TextStyle(fontSize: 18, color: Colors.black87),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return "Please enter your phone number";
                    } else if (!isValidPakistaniNumber(value.trim())) {
                      return "Please enter a valid Pakistani phone number";
                    }
                    return null;
                  },
                ),
                SizedBox(height: 15),
                TextFormField(
                  controller: serviceTypeController,
                  decoration: InputDecoration(
                    labelText: "Service Type",
                    labelStyle: TextStyle(
                      fontSize: 16,
                      color: Colors.cyan.shade900,
                    ),
                    filled: true,
                    fillColor: Colors.cyan.shade50,
                    contentPadding: EdgeInsets.symmetric(
                      vertical: 16,
                      horizontal: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(
                        color: Colors.cyan.shade700,
                        width: 2,
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(
                        color: Colors.cyan.shade300,
                        width: 1.5,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(
                        color: Colors.cyan.shade700,
                        width: 2,
                      ),
                    ),
                  ),
                  style: TextStyle(fontSize: 18, color: Colors.black87),
                  validator:
                      (value) =>
                          value == null || value.trim().isEmpty
                              ? "Please enter service type"
                              : null,
                ),
                SizedBox(height: 15),
                OutlinedButton.icon(
                  icon: Icon(Icons.calendar_today),
                  label: Text(formattedDateTime),
                  onPressed:
                      _hasPendingAppointment
                          ? null
                          : () => _selectDateTime(
                            context,
                          ), // Disable date picker too
                ),
                SizedBox(height: 15),
                DropdownButtonFormField<String>(
                  value: selectedTailorUid,
                  hint: Text(
                    "Select Tailor",
                    style: TextStyle(color: Colors.cyan.shade900, fontSize: 16),
                  ),
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: Colors.cyan.shade50,
                    contentPadding: EdgeInsets.symmetric(
                      vertical: 16,
                      horizontal: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(
                        color: Colors.cyan.shade700,
                        width: 2,
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(
                        color: Colors.cyan.shade200,
                        width: 1.5,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(
                        color: Colors.cyan.shade500,
                        width: 2,
                      ),
                    ),
                  ),
                  iconEnabledColor: Colors.cyan.shade900,
                  items:
                      tailorList.map((tailor) {
                        return DropdownMenuItem<String>(
                          value: tailor['uid'],
                          child: Text(
                            tailor['name'] ?? 'No Name',
                            style: TextStyle(
                              fontSize: 18,
                              color: Colors.black87,
                            ),
                          ),
                        );
                      }).toList(),
                  onChanged:
                      _hasPendingAppointment
                          ? null
                          : (value) {
                            // Disable dropdown too
                            setState(() {
                              selectedTailorUid = value;
                              selectedTailorName =
                                  tailorList.firstWhere(
                                    (tailor) => tailor['uid'] == value,
                                  )['name'];
                            });
                          },
                  validator:
                      (value) =>
                          value == null && !_hasPendingAppointment
                              ? "Please select a tailor"
                              : null,
                ),
                SizedBox(height: 30),
                // Disable the button if there's a pending appointment
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor:
                        _hasPendingAppointment
                            ? Colors
                                .grey // Dim button if pending
                            : Colors.cyan.shade400,
                    padding: EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: _hasPendingAppointment ? null : _submitAppointment,
                  child: Text(
                    "Submit Appointment",
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
                SizedBox(height: 20),
                if (_hasPendingAppointment)
                  Text(
                    "You have a pending appointment. Please wait for the tailor's response.",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.orange.shade800,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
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
