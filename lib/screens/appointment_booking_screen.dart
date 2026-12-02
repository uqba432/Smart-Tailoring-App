import 'dart:async';

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';

class AppointmentBookingScreen extends StatefulWidget {
  const AppointmentBookingScreen({super.key});

  @override
  State<AppointmentBookingScreen> createState() =>
      _AppointmentBookingScreenState();
}

class _AppointmentBookingScreenState extends State<AppointmentBookingScreen> {
  static const Color backgroundColor = Color(0xFF111827);
  static const Color cardColor = Color(0xFF1F2937);
  static const Color goldColor = Color(0xFFC6A56B);
  static const Color ivoryColor = Color(0xFFF5F1E8);
  static const Color mutedColor = Color(0xFF9CA3AF);
  static const Color disabledGoldColor = Color(0xFF927C59);

  final _formKey = GlobalKey<FormState>();

  final nameController = TextEditingController();
  final phoneController = TextEditingController();
  final serviceTypeController = TextEditingController();

  DateTime? selectedDateTime;
  String? selectedTailorName;
  String? selectedTailorUid;

  List<Map<String, String>> tailorList = [];

  bool _hasPendingAppointment = false;
  bool _isLoadingTailors = true;
  bool _isSubmitting = false;
  bool _statusCheckFailed = false;
  bool _isShowingStatusDialog = false;

  String? _pendingAppointmentDocId;

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>?
  _pendingAppointmentQuerySubscription;

  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>?
  _singleAppointmentStatusSubscription;

  @override
  void initState() {
    super.initState();
    _fetchTailors();
    _setupAppointmentStatusListener();
  }

  @override
  void dispose() {
    _pendingAppointmentQuerySubscription?.cancel();
    _singleAppointmentStatusSubscription?.cancel();

    nameController.dispose();
    phoneController.dispose();
    serviceTypeController.dispose();

    super.dispose();
  }

  // --------------------------------------------------
  // BUTTON STYLES
  // --------------------------------------------------

  ButtonStyle _goldButtonStyle() {
    return ElevatedButton.styleFrom(
      backgroundColor: goldColor,
      foregroundColor: backgroundColor,
      disabledBackgroundColor: disabledGoldColor,
      disabledForegroundColor: ivoryColor,
      elevation: 0,
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 13),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ).copyWith(
      overlayColor: WidgetStateProperty.all(backgroundColor.withOpacity(0.10)),
    );
  }

  ButtonStyle _goldTextButtonStyle() {
    return TextButton.styleFrom(
      foregroundColor: goldColor,
      disabledForegroundColor: mutedColor,
      textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    );
  }

  // --------------------------------------------------
  // SNACKBAR
  // --------------------------------------------------

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: cardColor,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
  }

  // --------------------------------------------------
  // FETCH TAILORS
  // --------------------------------------------------

  Future<void> _fetchTailors() async {
    if (!mounted) return;

    setState(() {
      _isLoadingTailors = true;
    });

    try {
      final snapshot =
          await FirebaseFirestore.instance.collection('tailors').get();

      final fetchedTailors =
          snapshot.docs.map((doc) {
            final data = doc.data();

            return <String, String>{
              'name': (data['name'] ?? 'No Name').toString(),
              'uid': doc.id,
            };
          }).toList();

      if (!mounted) return;

      setState(() {
        tailorList = fetchedTailors;
        _isLoadingTailors = false;
      });
    } catch (e) {
      debugPrint('Tailor Fetch Error: $e');

      if (!mounted) return;

      setState(() {
        _isLoadingTailors = false;
      });

      _showMessage('Unable to load tailors. Please try again.');
    }
  }

  // --------------------------------------------------
  // PENDING APPOINTMENT LISTENER
  // --------------------------------------------------

  void _setupAppointmentStatusListener() {
    final user = FirebaseAuth.instance.currentUser;

    if (!mounted) return;

    if (user == null) {
      setState(() {
        _hasPendingAppointment = false;
        _statusCheckFailed = false;
        _pendingAppointmentDocId = null;
      });
      return;
    }

    _pendingAppointmentQuerySubscription?.cancel();
    _singleAppointmentStatusSubscription?.cancel();

    _singleAppointmentStatusSubscription = null;
    _pendingAppointmentDocId = null;

    setState(() {
      _statusCheckFailed = false;
    });

    _pendingAppointmentQuerySubscription = FirebaseFirestore.instance
        .collection('appointments')
        .where('customerUid', isEqualTo: user.uid)
        .where('status', isEqualTo: 'pending')
        .limit(1)
        .snapshots()
        .listen(
          (querySnapshot) {
            if (!mounted) return;

            if (querySnapshot.docs.isEmpty) {
              setState(() {
                _hasPendingAppointment = false;
                _pendingAppointmentDocId = null;
                _statusCheckFailed = false;
              });

              _singleAppointmentStatusSubscription?.cancel();
              _singleAppointmentStatusSubscription = null;

              return;
            }

            final docId = querySnapshot.docs.first.id;
            final previousDocId = _pendingAppointmentDocId;

            setState(() {
              _hasPendingAppointment = true;
              _statusCheckFailed = false;
            });

            // Same document: existing listener is already active.
            if (previousDocId == docId &&
                _singleAppointmentStatusSubscription != null) {
              return;
            }

            _pendingAppointmentDocId = docId;

            _singleAppointmentStatusSubscription?.cancel();
            _singleAppointmentStatusSubscription = null;

            _singleAppointmentStatusSubscription = FirebaseFirestore.instance
                .collection('appointments')
                .doc(docId)
                .snapshots()
                .listen(
                  (docSnapshot) {
                    if (!mounted) return;

                    if (!docSnapshot.exists) {
                      setState(() {
                        _hasPendingAppointment = false;
                        _pendingAppointmentDocId = null;
                      });

                      _singleAppointmentStatusSubscription?.cancel();
                      _singleAppointmentStatusSubscription = null;
                      return;
                    }

                    final data = docSnapshot.data();
                    if (data == null) return;

                    final currentStatus =
                        (data['status'] ?? 'pending').toString().toLowerCase();

                    if (currentStatus != 'pending') {
                      setState(() {
                        _hasPendingAppointment = false;
                        _pendingAppointmentDocId = null;
                      });

                      _singleAppointmentStatusSubscription?.cancel();
                      _singleAppointmentStatusSubscription = null;

                      _showAppointmentUpdate(currentStatus);
                    }
                  },
                  onError: (error) {
                    debugPrint('Appointment Status Error: $error');
                  },
                );
          },
          onError: (error) {
            debugPrint('Pending Appointment Listener Error: $error');

            if (!mounted) return;

            setState(() {
              _statusCheckFailed = true;
            });
          },
        );
  }

  // --------------------------------------------------
  // APPOINTMENT STATUS DIALOG
  // --------------------------------------------------

  void _showAppointmentUpdate(String status) {
    if (!mounted || _isShowingStatusDialog) return;

    _isShowingStatusDialog = true;

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) {
        _isShowingStatusDialog = false;
        return;
      }

      final isAccepted = status == 'accepted';

      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          return Dialog(
            backgroundColor: cardColor,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
              side: BorderSide(color: goldColor.withOpacity(0.35)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isAccepted
                        ? Icons.check_circle_outline_rounded
                        : Icons.info_outline_rounded,
                    color: goldColor,
                    size: 55,
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Appointment Update',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: ivoryColor,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    isAccepted
                        ? 'Your appointment has been accepted.'
                        : status == 'declined'
                        ? 'Your appointment was declined. You can try booking again.'
                        : 'Your appointment status has been updated to $status.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: mutedColor,
                      fontSize: 14,
                      height: 1.6,
                    ),
                  ),
                  const SizedBox(height: 22),
                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pop(dialogContext);
                      },
                      style: _goldButtonStyle(),
                      child: const Text(
                        'OK',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );

      _isShowingStatusDialog = false;
    });
  }

  // --------------------------------------------------
  // DATE AND TIME PICKER THEME
  // --------------------------------------------------

  ThemeData _pickerTheme(BuildContext context) {
    final baseTheme = Theme.of(context);

    return baseTheme.copyWith(
      colorScheme: const ColorScheme.dark(
        primary: goldColor,
        onPrimary: backgroundColor,
        secondary: goldColor,
        onSecondary: backgroundColor,
        surface: cardColor,
        onSurface: ivoryColor,
      ),
      dialogTheme: const DialogThemeData(
        backgroundColor: cardColor,
        surfaceTintColor: Colors.transparent,
      ),
      textButtonTheme: TextButtonThemeData(style: _goldTextButtonStyle()),
      elevatedButtonTheme: ElevatedButtonThemeData(style: _goldButtonStyle()),
    );
  }

  // --------------------------------------------------
  // DATE AND TIME PICKER
  // --------------------------------------------------

  Future<void> _selectDateTime(BuildContext context) async {
    if (_hasPendingAppointment || _isSubmitting) return;

    final now = DateTime.now();
    final today = DateUtils.dateOnly(now);

    final pickedDate = await showDatePicker(
      context: context,
      initialDate: today.add(const Duration(days: 1)),
      firstDate: today,
      lastDate: today.add(const Duration(days: 365)),
      builder: (context, child) {
        return Theme(data: _pickerTheme(context), child: child!);
      },
    );

    if (pickedDate == null || !mounted) return;

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(now.add(const Duration(hours: 1))),
      builder: (context, child) {
        return Theme(data: _pickerTheme(context), child: child!);
      },
    );

    if (pickedTime == null || !mounted) return;

    final result = DateTime(
      pickedDate.year,
      pickedDate.month,
      pickedDate.day,
      pickedTime.hour,
      pickedTime.minute,
    );

    if (!result.isAfter(DateTime.now())) {
      _showMessage('Please select a future date and time.');
      return;
    }

    setState(() {
      selectedDateTime = result;
    });
  }

  // --------------------------------------------------
  // PHONE VALIDATION
  // --------------------------------------------------

  bool isValidPakistaniNumber(String number) {
    final pattern = RegExp(r'^(03[0-9]{9})$');
    return pattern.hasMatch(number);
  }

  // --------------------------------------------------
  // SUBMIT APPOINTMENT
  // --------------------------------------------------

  Future<void> _submitAppointment() async {
    if (_isSubmitting) return;

    if (_statusCheckFailed) {
      _showMessage(
        'Unable to verify your appointment status. Please try again later.',
      );
      return;
    }

    if (_hasPendingAppointment) {
      _showMessage(
        "You already have a pending appointment. Please wait for the tailor's response.",
      );
      return;
    }

    if (!_formKey.currentState!.validate()) return;

    if (selectedDateTime == null) {
      _showMessage('Please select your appointment date and time.');
      return;
    }

    if (!selectedDateTime!.isAfter(DateTime.now())) {
      _showMessage('Please select a future date and time.');
      return;
    }

    if (selectedTailorUid == null || selectedTailorName == null) {
      _showMessage('Please select a tailor.');
      return;
    }

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      _showMessage('Please login to book an appointment.');
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      final newAppointmentRef = await FirebaseFirestore.instance
          .collection('appointments')
          .add({
            'name': nameController.text.trim(),
            'phone': phoneController.text.trim(),
            'serviceType': serviceTypeController.text.trim(),
            'dateTime': Timestamp.fromDate(selectedDateTime!),
            'tailorName': selectedTailorName,
            'tailorUid': selectedTailorUid,
            'customerUid': user.uid,
            'customerEmail': user.email,
            'status': 'pending',
            'createdAt': FieldValue.serverTimestamp(),
          });

      if (!mounted) return;

      nameController.clear();
      phoneController.clear();
      serviceTypeController.clear();

      setState(() {
        selectedDateTime = null;
        selectedTailorName = null;
        selectedTailorUid = null;
        _hasPendingAppointment = true;
        _pendingAppointmentDocId = newAppointmentRef.id;
        _isSubmitting = false;
      });

      _showSubmissionDialog();
    } catch (e) {
      debugPrint('Appointment Submission Error: $e');

      if (!mounted) return;

      setState(() {
        _isSubmitting = false;
      });

      _showMessage('Unable to submit your appointment. Please try again.');
    }
  }

  // --------------------------------------------------
  // SUBMISSION DIALOG
  // --------------------------------------------------

  void _showSubmissionDialog() {
    if (!mounted) return;

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: cardColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
            side: BorderSide(color: goldColor.withOpacity(0.35)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.check_circle_outline_rounded,
                  color: goldColor,
                  size: 58,
                ),
                const SizedBox(height: 18),
                const Text(
                  'Appointment Submitted',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: ivoryColor,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Your appointment has been submitted successfully. You can check its status from Appointment Status.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: mutedColor,
                    fontSize: 14,
                    height: 1.6,
                  ),
                ),
                const SizedBox(height: 22),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(dialogContext);
                    },
                    style: _goldButtonStyle(),
                    child: const Text(
                      'OK',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // --------------------------------------------------
  // INPUT DECORATION
  // --------------------------------------------------

  InputDecoration _inputDecoration({
    required String label,
    required IconData icon,
    String? hint,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      labelStyle: const TextStyle(color: mutedColor, fontSize: 14),
      hintStyle: const TextStyle(color: Colors.white38, fontSize: 13),
      prefixIcon: Icon(icon, color: goldColor, size: 20),
      filled: true,
      fillColor: backgroundColor.withOpacity(0.65),
      contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 18),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: goldColor.withOpacity(0.18)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: goldColor.withOpacity(0.20)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: goldColor, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Colors.redAccent),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Colors.redAccent),
      ),
    );
  }

  // --------------------------------------------------
  // FORM FIELD WIDGETS
  // --------------------------------------------------

  Widget _buildNameField() {
    return TextFormField(
      controller: nameController,
      enabled: !_hasPendingAppointment && !_isSubmitting,
      textCapitalization: TextCapitalization.words,
      style: const TextStyle(color: ivoryColor, fontSize: 14),
      decoration: _inputDecoration(
        label: 'Full Name',
        icon: Icons.person_outline_rounded,
        hint: 'Enter your name',
      ),
      validator: (value) {
        if (value == null || value.trim().isEmpty) {
          return 'Please enter your name';
        }
        return null;
      },
    );
  }

  Widget _buildPhoneField() {
    return TextFormField(
      controller: phoneController,
      enabled: !_hasPendingAppointment && !_isSubmitting,
      keyboardType: TextInputType.phone,
      style: const TextStyle(color: ivoryColor, fontSize: 14),
      decoration: _inputDecoration(
        label: 'Phone Number',
        icon: Icons.phone_outlined,
        hint: '03XXXXXXXXX',
      ),
      validator: (value) {
        if (value == null || value.trim().isEmpty) {
          return 'Please enter your phone number';
        }

        if (!isValidPakistaniNumber(value.trim())) {
          return 'Enter a valid number (03XXXXXXXXX)';
        }

        return null;
      },
    );
  }

  Widget _buildServiceField() {
    return TextFormField(
      controller: serviceTypeController,
      enabled: !_hasPendingAppointment && !_isSubmitting,
      textCapitalization: TextCapitalization.sentences,
      style: const TextStyle(color: ivoryColor, fontSize: 14),
      decoration: _inputDecoration(
        label: 'Service Type',
        icon: Icons.design_services_outlined,
        hint: 'e.g. Suit Stitching',
      ),
      validator: (value) {
        if (value == null || value.trim().isEmpty) {
          return 'Please enter service type';
        }
        return null;
      },
    );
  }

  Widget _buildDatePicker() {
    final formattedDateTime =
        selectedDateTime != null
            ? DateFormat('dd MMM yyyy  •  hh:mm a').format(selectedDateTime!)
            : 'Select appointment date & time';

    return InkWell(
      onTap:
          (_hasPendingAppointment || _isSubmitting)
              ? null
              : () => _selectDateTime(context),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 17),
        decoration: BoxDecoration(
          color: backgroundColor.withOpacity(0.65),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: goldColor.withOpacity(0.22)),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.calendar_month_outlined,
              color: goldColor,
              size: 21,
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Appointment Date & Time',
                    style: TextStyle(color: mutedColor, fontSize: 11),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    formattedDateTime,
                    softWrap: true,
                    style: TextStyle(
                      color: selectedDateTime == null ? mutedColor : ivoryColor,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.arrow_forward_ios_rounded,
              color: goldColor,
              size: 15,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTailorDropdown() {
    return DropdownButtonFormField<String>(
      value: selectedTailorUid,
      isExpanded: true,
      dropdownColor: cardColor,
      style: const TextStyle(color: ivoryColor, fontSize: 14),
      icon: const Icon(Icons.keyboard_arrow_down_rounded, color: goldColor),
      decoration: _inputDecoration(
        label: 'Select Tailor',
        icon: Icons.person_pin_outlined,
      ),
      hint: Text(
        _isLoadingTailors
            ? 'Loading tailors...'
            : tailorList.isEmpty
            ? 'No tailors available'
            : 'Choose your tailor',
        style: const TextStyle(color: mutedColor, fontSize: 13),
      ),
      items:
          tailorList.map((tailor) {
            return DropdownMenuItem<String>(
              value: tailor['uid'],
              child: Text(
                tailor['name'] ?? 'No Name',
                overflow: TextOverflow.ellipsis,
              ),
            );
          }).toList(),
      onChanged:
          (_hasPendingAppointment ||
                  _isSubmitting ||
                  _isLoadingTailors ||
                  tailorList.isEmpty)
              ? null
              : (value) {
                if (value == null) return;

                final selected = tailorList.firstWhere(
                  (tailor) => tailor['uid'] == value,
                );

                setState(() {
                  selectedTailorUid = value;
                  selectedTailorName = selected['name'];
                });
              },
      validator: (value) {
        if (value == null && !_hasPendingAppointment) {
          return 'Please select a tailor';
        }
        return null;
      },
    );
  }

  // --------------------------------------------------
  // PENDING APPOINTMENT NOTICE
  // --------------------------------------------------

  Widget _buildPendingNotice() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: goldColor.withOpacity(0.09),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: goldColor.withOpacity(0.35)),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.hourglass_top_rounded, color: goldColor, size: 23),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Appointment Pending',
                  style: TextStyle(
                    color: goldColor,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  "You already have a pending appointment. Please wait for the tailor's response before booking another one.",
                  style: TextStyle(
                    color: mutedColor,
                    fontSize: 12,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // --------------------------------------------------
  // MAIN SCREEN
  // --------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: backgroundColor,
        elevation: 0,
        centerTitle: false,
        iconTheme: const IconThemeData(color: goldColor),
        title: const Text(
          'Book Appointment',
          style: TextStyle(
            color: ivoryColor,
            fontSize: 20,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.3,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 22),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildHeader(),
                  const SizedBox(height: 22),
                  _buildFormCard(),
                  const SizedBox(height: 22),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF293448), Color(0xFF1F2937)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: goldColor.withOpacity(0.28)),
      ),
      child: Row(
        children: [
          Container(
            height: 58,
            width: 58,
            decoration: BoxDecoration(
              color: goldColor.withOpacity(0.13),
              borderRadius: BorderRadius.circular(17),
            ),
            child: const Icon(
              Icons.calendar_month_rounded,
              color: goldColor,
              size: 30,
            ),
          ),
          const SizedBox(width: 16),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Schedule Your Visit',
                  style: TextStyle(
                    color: ivoryColor,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 7),
                Text(
                  'Choose your preferred service, tailor and appointment time.',
                  style: TextStyle(
                    color: mutedColor,
                    fontSize: 12,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFormCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(23),
        border: Border.all(color: goldColor.withOpacity(0.24)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.18),
            blurRadius: 18,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Appointment Information',
              style: TextStyle(
                color: ivoryColor,
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 7),
            const Text(
              'Please provide your details below.',
              style: TextStyle(color: mutedColor, fontSize: 12),
            ),
            const SizedBox(height: 22),
            LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 540;
                const spacing = 15.0;

                final fieldWidth =
                    isWide
                        ? (constraints.maxWidth - spacing) / 2
                        : constraints.maxWidth;

                return Wrap(
                  spacing: spacing,
                  runSpacing: 17,
                  children: [
                    SizedBox(width: fieldWidth, child: _buildNameField()),
                    SizedBox(width: fieldWidth, child: _buildPhoneField()),
                    SizedBox(
                      width: constraints.maxWidth,
                      child: _buildServiceField(),
                    ),
                    SizedBox(
                      width: constraints.maxWidth,
                      child: _buildDatePicker(),
                    ),
                    SizedBox(
                      width: constraints.maxWidth,
                      child: _buildTailorDropdown(),
                    ),
                  ],
                );
              },
            ),
            if (_isLoadingTailors) ...[
              const SizedBox(height: 12),
              const LinearProgressIndicator(
                color: goldColor,
                backgroundColor: backgroundColor,
              ),
            ],
            if (!_isLoadingTailors && tailorList.isEmpty) ...[
              const SizedBox(height: 12),
              const Text(
                'No tailors found. Please try again later.',
                style: TextStyle(color: mutedColor, fontSize: 12),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  style: _goldTextButtonStyle(),
                  onPressed: _fetchTailors,
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('Reload Tailors'),
                ),
              ),
            ],
            if (_statusCheckFailed) ...[
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.redAccent.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(color: Colors.redAccent.withOpacity(0.3)),
                ),
                child: const Text(
                  'We could not verify your appointment status. Booking is temporarily disabled to prevent duplicate appointments.',
                  style: TextStyle(
                    color: Colors.redAccent,
                    fontSize: 12,
                    height: 1.5,
                  ),
                ),
              ),
              TextButton.icon(
                style: _goldTextButtonStyle(),
                onPressed: _setupAppointmentStatusListener,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Retry Status Check'),
              ),
            ],
            if (_hasPendingAppointment) ...[
              const SizedBox(height: 20),
              _buildPendingNotice(),
            ],
            const SizedBox(height: 25),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed:
                    (_hasPendingAppointment ||
                            _isSubmitting ||
                            _statusCheckFailed ||
                            _isLoadingTailors ||
                            tailorList.isEmpty)
                        ? null
                        : _submitAppointment,
                style: ElevatedButton.styleFrom(
                  backgroundColor: goldColor,
                  disabledBackgroundColor: disabledGoldColor,
                  foregroundColor: backgroundColor,
                  disabledForegroundColor: ivoryColor,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                ),
                child:
                    _isSubmitting
                        ? const SizedBox(
                          height: 22,
                          width: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: backgroundColor,
                          ),
                        )
                        : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.calendar_month_rounded, size: 20),
                            const SizedBox(width: 10),
                            Text(
                              _hasPendingAppointment
                                  ? 'Appointment Pending'
                                  : 'Submit Appointment',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.3,
                              ),
                            ),
                          ],
                        ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
