import 'dart:async';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:audioplayers/audioplayers.dart';

import 'incoming_orders_screen.dart';
import 'completed_orders_screen.dart';
import 'update_status_screen.dart';
import 'profile_screen.dart';
import 'appointments_screen.dart';

class TailorDashboardScreen extends StatefulWidget {
  const TailorDashboardScreen({super.key});

  @override
  State<TailorDashboardScreen> createState() => _TailorDashboardScreenState();
}

class _TailorDashboardScreenState extends State<TailorDashboardScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  String? _currentTailorId;

  FlutterLocalNotificationsPlugin? flutterLocalNotificationsPlugin;
  AudioPlayer? audioPlayer;

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _orderSubscription;

  bool _hasReceivedInitialSnapshot = false;

  static const Color midnight = Color(0xFF111827);
  static const Color champagne = Color(0xFFC6A56B);
  static const Color ivory = Color(0xFFF5F1E8);
  static const Color olive = Color(0xFF26352F);
  static const Color muted = Color(0xFF667085);

  @override
  void initState() {
    super.initState();

    _initializeNotifications();
    _initializeAudioPlayer();
    _getCurrentTailorIdAndStartListening();
  }

  // --------------------------------------------------
  // INITIALIZATION
  // --------------------------------------------------

  Future<void> _getCurrentTailorIdAndStartListening() async {
    final currentUser = FirebaseAuth.instance.currentUser;

    if (currentUser == null) {
      debugPrint('Tailor is not logged in.');
      return;
    }

    if (!mounted) return;

    setState(() {
      _currentTailorId = currentUser.uid;
    });

    _startNewOrderListener();
  }

  Future<void> _initializeNotifications() async {
    try {
      flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();

      const AndroidInitializationSettings androidSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');

      const InitializationSettings initializationSettings =
          InitializationSettings(android: androidSettings);

      await flutterLocalNotificationsPlugin!.initialize(
        initializationSettings,
        onDidReceiveNotificationResponse: (
          NotificationResponse response,
        ) async {
          final payload = response.payload;

          if (payload != null && payload.startsWith('order_')) {
            final orderId = payload.substring(6);

            debugPrint('Notification tapped for order: $orderId');

            if (!mounted) return;

            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => IncomingOrdersScreen()),
            );
          }
        },
      );
    } catch (error) {
      debugPrint('Notification initialization error: $error');
    }
  }

  void _initializeAudioPlayer() {
    audioPlayer = AudioPlayer();
  }

  // --------------------------------------------------
  // REAL-TIME NEW ORDER LISTENER
  // --------------------------------------------------

  void _startNewOrderListener() {
    if (_currentTailorId == null) {
      debugPrint('Cannot start order listener: Tailor ID is null.');
      return;
    }

    _orderSubscription?.cancel();
    _hasReceivedInitialSnapshot = false;

    _orderSubscription = _firestore
        .collection('orders')
        .where('tailorId', isEqualTo: _currentTailorId)
        .where('status', isEqualTo: 'pending')
        .snapshots()
        .listen(
          (snapshot) {
            // First snapshot contains existing pending orders.
            // Do not play alerts for those old orders.
            if (!_hasReceivedInitialSnapshot) {
              _hasReceivedInitialSnapshot = true;
              debugPrint('Initial orders snapshot received.');
              return;
            }

            for (final change in snapshot.docChanges) {
              if (change.type == DocumentChangeType.added) {
                final newOrderData = change.doc.data();
                final orderId = change.doc.id;

                final customerName =
                    newOrderData?['customerName']?.toString() ??
                    'Unknown Customer';

                debugPrint('New order detected: $orderId');

                _showDashboardSnackBar(
                  'New Order Arrived!',
                  'Order from $customerName',
                );

                _playCustomSound();
              }
            }
          },
          onError: (error) {
            debugPrint('Error listening to new orders: $error');
          },
        );
  }

  // --------------------------------------------------
  // NEW ORDER ALERT
  // --------------------------------------------------

  void _showDashboardSnackBar(String title, String body) {
    if (!mounted) return;

    final messenger = ScaffoldMessenger.of(context);

    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: midnight,
          duration: const Duration(seconds: 5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: champagne, width: 1),
          ),
          content: Row(
            children: [
              const Icon(
                Icons.notifications_active_rounded,
                color: champagne,
                size: 28,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: champagne,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      body,
                      style: const TextStyle(color: Colors.white, fontSize: 13),
                    ),
                  ],
                ),
              ),
            ],
          ),
          action: SnackBarAction(
            label: 'VIEW ORDERS',
            textColor: champagne,
            onPressed: () {
              if (!mounted) return;

              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => IncomingOrdersScreen()),
              );
            },
          ),
        ),
      );
  }

  Future<void> _playCustomSound() async {
    try {
      if (audioPlayer != null) {
        await audioPlayer!.play(AssetSource('sounds/new_order_alert.mp3'));
      }
    } catch (error) {
      debugPrint('Error playing order alert sound: $error');
    }
  }

  // --------------------------------------------------
  // LOGOUT
  // --------------------------------------------------

  Future<void> _logout() async {
    try {
      await FirebaseAuth.instance.signOut();

      await _orderSubscription?.cancel();
      _orderSubscription = null;

      if (!mounted) return;

      Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
    } catch (error) {
      debugPrint('Logout error: $error');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Logout nahi ho saka. Dobara try karein.'),
        ),
      );
    }
  }

  // --------------------------------------------------
  // NAVIGATION
  // --------------------------------------------------

  void _openScreen(Widget screen) {
    Navigator.pop(context);

    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  // --------------------------------------------------
  // DASHBOARD
  // --------------------------------------------------

  @override
  Widget build(BuildContext context) {
    if (_currentTailorId == null) {
      return Scaffold(
        backgroundColor: midnight,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.content_cut_rounded, color: champagne, size: 48),
              const SizedBox(height: 22),
              const CircularProgressIndicator(color: champagne),
              const SizedBox(height: 18),
              Text(
                'Loading your dashboard...',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.8),
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: ivory,

      appBar: AppBar(
        backgroundColor: midnight,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        title: const Text(
          'Tailor Dashboard',
          style: TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.3,
          ),
        ),
        iconTheme: const IconThemeData(color: champagne),
        actions: [
          IconButton(
            tooltip: 'Profile',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => ProfileScreen()),
              );
            },
            icon: const Icon(
              Icons.account_circle_outlined,
              color: champagne,
              size: 27,
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),

      drawer: _buildDrawer(),

      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 22, 18, 30),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1150),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildWelcomeCard(),

                  const SizedBox(height: 28),

                  const Text(
                    'Dashboard Overview',
                    style: TextStyle(
                      color: midnight,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 7),

                  const Text(
                    'Manage your orders, appointments and profile.',
                    style: TextStyle(color: muted, fontSize: 14),
                  ),

                  const SizedBox(height: 22),

                  LayoutBuilder(
                    builder: (context, constraints) {
                      int columns = 2;

                      if (constraints.maxWidth >= 600) {
                        columns = 3;
                      }

                      if (constraints.maxWidth >= 950) {
                        columns = 4;
                      }

                      const spacing = 16.0;

                      final itemWidth =
                          (constraints.maxWidth - spacing * (columns - 1)) /
                          columns;

                      return Wrap(
                        spacing: spacing,
                        runSpacing: spacing,
                        children: [
                          _buildDashboardItem(
                            width: itemWidth,
                            imagePath: 'assets/icons/incoming.png',
                            icon: Icons.shopping_bag_outlined,
                            label: 'Incoming Orders',
                            subtitle: 'View new orders',
                            onTap: () => _openScreen(IncomingOrdersScreen()),
                          ),

                          _buildDashboardItem(
                            width: itemWidth,
                            imagePath: 'assets/icons/completed.png',
                            icon: Icons.task_alt_rounded,
                            label: 'Completed Orders',
                            subtitle: 'View completed work',
                            onTap: () => _openScreen(CompletedOrdersScreen()),
                          ),

                          _buildDashboardItem(
                            width: itemWidth,
                            imagePath: 'assets/icons/status.png',
                            icon: Icons.sync_rounded,
                            label: 'Update Status',
                            subtitle: 'Manage order status',
                            onTap: () => _openScreen(UpdateStatusScreen()),
                          ),

                          _buildDashboardItem(
                            width: itemWidth,
                            imagePath:
                                'assets/icons/appointment_screen_tailor.png',
                            icon: Icons.calendar_month_outlined,
                            label: 'Appointments',
                            subtitle: 'Manage appointments',
                            onTap: () => _openScreen(AppointmentsScreen()),
                          ),

                          _buildDashboardItem(
                            width: itemWidth,
                            imagePath: 'assets/icons/tailor_profile.png',
                            icon: Icons.person_outline_rounded,
                            label: 'My Profile',
                            subtitle: 'View your account',
                            onTap: () => _openScreen(ProfileScreen()),
                          ),

                          _buildDashboardItem(
                            width: itemWidth,
                            imagePath: 'assets/icons/logout.png',
                            icon: Icons.logout_rounded,
                            label: 'Logout',
                            subtitle: 'Sign out of account',
                            onTap: _logout,
                            isLogout: true,
                          ),
                        ],
                      );
                    },
                  ),

                  const SizedBox(height: 28),

                  _buildFooter(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // --------------------------------------------------
  // WELCOME CARD
  // --------------------------------------------------

  Widget _buildWelcomeCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: midnight,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: champagne.withValues(alpha: 0.65), width: 1),
        boxShadow: [
          BoxShadow(
            color: midnight.withValues(alpha: 0.12),
            blurRadius: 18,
            offset: const Offset(0, 8),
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
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 2,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Welcome, Tailor!',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 25,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 9),
                Text(
                  'Your workspace for managing orders and appointments.',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.75),
                    fontSize: 13,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 66,
            height: 66,
            decoration: BoxDecoration(
              color: champagne.withValues(alpha: 0.13),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: champagne.withValues(alpha: 0.65)),
            ),
            child: const Icon(
              Icons.content_cut_rounded,
              color: champagne,
              size: 34,
            ),
          ),
        ],
      ),
    );
  }

  // --------------------------------------------------
  // DASHBOARD CARDS
  // --------------------------------------------------

  Widget _buildDashboardItem({
    required double width,
    required String imagePath,
    required IconData icon,
    required String label,
    required String subtitle,
    required VoidCallback onTap,
    bool isLogout = false,
  }) {
    final accent = isLogout ? const Color(0xFFB42318) : champagne;

    return SizedBox(
      width: width,
      height: 190,
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(22),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color:
                    isLogout
                        ? const Color(0xFFE8C9C5)
                        : const Color(0xFFEAE4D8),
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color:
                        isLogout
                            ? const Color(0xFFFEF3F2)
                            : const Color(0xFFF7F2E8),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(13),
                    child: Image.asset(
                      imagePath,
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) {
                        return Icon(icon, color: accent, size: 38);
                      },
                    ),
                  ),
                ),

                const SizedBox(height: 13),

                Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: midnight,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 5),

                Text(
                  subtitle,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: muted, fontSize: 11),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // --------------------------------------------------
  // DRAWER
  // --------------------------------------------------

  Widget _buildDrawer() {
    return Drawer(
      backgroundColor: ivory,
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(22, 60, 22, 28),
            decoration: const BoxDecoration(
              color: midnight,
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(25),
                bottomRight: Radius.circular(25),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    color: champagne.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(17),
                    border: Border.all(color: champagne),
                  ),
                  child: const Icon(
                    Icons.content_cut_rounded,
                    color: champagne,
                    size: 30,
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  'SMART TAILORING',
                  style: TextStyle(
                    color: champagne,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 2,
                  ),
                ),
                const SizedBox(height: 7),
                const Text(
                  'Tailor Workspace',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 15),

          _drawerItem(
            icon: Icons.home_outlined,
            title: 'Home',
            onTap: () => Navigator.pop(context),
          ),

          _drawerItem(
            icon: Icons.shopping_bag_outlined,
            title: 'Incoming Orders',
            onTap: () => _openScreen(IncomingOrdersScreen()),
          ),

          _drawerItem(
            icon: Icons.task_alt_rounded,
            title: 'Completed Orders',
            onTap: () => _openScreen(CompletedOrdersScreen()),
          ),

          _drawerItem(
            icon: Icons.calendar_month_outlined,
            title: 'Appointments',
            onTap: () => _openScreen(AppointmentsScreen()),
          ),

          _drawerItem(
            icon: Icons.person_outline_rounded,
            title: 'Profile',
            onTap: () => _openScreen(ProfileScreen()),
          ),

          const Spacer(),

          const Divider(color: Color(0xFFEAE4D8), indent: 18, endIndent: 18),

          _drawerItem(
            icon: Icons.logout_rounded,
            title: 'Logout',
            iconColor: const Color(0xFFB42318),
            onTap: _logout,
          ),

          const SizedBox(height: 18),
        ],
      ),
    );
  }

  Widget _drawerItem({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    Color iconColor = olive,
  }) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 24),
      leading: Icon(icon, color: iconColor, size: 23),
      title: Text(
        title,
        style: const TextStyle(
          color: midnight,
          fontWeight: FontWeight.w600,
          fontSize: 14,
        ),
      ),
      onTap: onTap,
    );
  }

  // --------------------------------------------------
  // FOOTER
  // --------------------------------------------------

  Widget _buildFooter() {
    return Center(
      child: Column(
        children: [
          Container(width: 45, height: 2, color: champagne),
          const SizedBox(height: 12),
          const Text(
            'SMART TAILORING',
            style: TextStyle(
              color: muted,
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 2,
            ),
          ),
          const SizedBox(height: 5),
          const Text(
            'Professional Tailor Workspace',
            style: TextStyle(color: muted, fontSize: 12),
          ),
        ],
      ),
    );
  }

  // --------------------------------------------------
  // DISPOSE
  // --------------------------------------------------

  @override
  void dispose() {
    _orderSubscription?.cancel();
    audioPlayer?.dispose();
    super.dispose();
  }
}
