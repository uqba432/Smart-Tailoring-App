import 'dart:async'; // Import for StreamSubscription

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart'; // Import Firestore
import 'package:flutter_local_notifications/flutter_local_notifications.dart'; // For local notifications
import 'package:audioplayers/audioplayers.dart'; // For custom sounds

// Import other screens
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

  // StreamSubscription to manage the Firestore listener's lifecycle
  StreamSubscription<QuerySnapshot>? _orderSubscription;

  @override
  void initState() {
    super.initState();
    _initializeNotifications();
    _initializeAudioPlayer();
    _getCurrentTailorIdAndStartListening(); // Get ID and start listener
  }

  Future<void> _getCurrentTailorIdAndStartListening() async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser != null) {
      setState(() {
        _currentTailorId = currentUser.uid;
      });
      _startNewOrderListener(); // Start listening once we have the tailor ID
    } else {
      print("Tailor not logged in on dashboard init.");
      // In a real app, you might want to show a login prompt or navigate to login.
      // For now, if no user, the listener won't start.
    }
  }

  void _initializeNotifications() {
    flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    // **CRITICAL CHANGE: Removed DarwinInitializationSettings entirely**
    // This will make the plugin only initialize for Android.

    final InitializationSettings
    initializationSettings = InitializationSettings(
      android: initializationSettingsAndroid,
      // Omit the 'iOS' parameter to prevent iOS-specific initialization errors
      // iOS: initializationSettingsDarwin, // <-- REMOVED THIS LINE
    );

    flutterLocalNotificationsPlugin!.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) async {
        // This callback will now only trigger for Android notifications.
        if (response.payload != null &&
            response.payload!.startsWith('order_')) {
          String orderId = response.payload!.substring(6);
          print('Notification tapped on dashboard for order: $orderId');
          // Navigate to IncomingOrdersScreen or specific order details
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => IncomingOrdersScreen()),
          );
        }
      },
    );
  }

  void _initializeAudioPlayer() {
    audioPlayer = AudioPlayer();
    // Optional: Preload sound for faster playback if needed
    // audioPlayer?.setSourceAsset('sounds/new_order_alert.mp3');
  }

  // --- Core Listener Function ---
  void _startNewOrderListener() {
    if (_currentTailorId == null) {
      print("Cannot start listener: Tailor ID is null.");
      return;
    }

    // Cancel any existing subscription to avoid duplicates if ID changes
    _orderSubscription?.cancel();

    _orderSubscription = _firestore
        .collection('orders')
        .where('tailorId', isEqualTo: _currentTailorId)
        .where(
          'status',
          isEqualTo: 'pending',
        ) // Only listen for new pending orders
        .snapshots() // Get the real-time stream!
        .listen(
          (QuerySnapshot snapshot) {
            // Iterate through document changes to find new additions
            for (var change in snapshot.docChanges) {
              if (change.type == DocumentChangeType.added) {
                final newOrderData = change.doc.data() as Map<String, dynamic>;
                final orderId = change.doc.id; // Get the document ID as orderId
                final customerName =
                    newOrderData['customerName'] ?? 'Unknown Customer';

                print('New order detected on Dashboard: $orderId');

                // Trigger your in-app visual alert (SnackBar)
                _showDashboardSnackBar(
                  'New Order Arrived!',
                  'Order from $customerName',
                  orderId: orderId,
                );

                // Play custom sound
                _playCustomSound();

                // Optionally, update a badge count on the "Incoming Orders" tile
                // This would require a state management solution (Provider, Riverpod, etc.)
                // that allows the dashboard to react to this event. (Beyond current scope but good to know)
              }
            }
          },
          onError: (error) {
            print("Error listening to new orders: $error");
          },
        );
  }

  // Function to show the SnackBar on the dashboard
  Future<void> _showDashboardSnackBar(
    String title,
    String body, {
    String? orderId,
  }) async {
    // Ensure context is still valid before showing SnackBar
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$title\n$body'),
        duration: const Duration(
          seconds: 5,
        ), // Keep it a bit longer to be noticed
        backgroundColor: Colors.cyan.shade700,
        action: SnackBarAction(
          label: 'View Orders',
          textColor: Colors.white,
          onPressed: () {
            // Navigate to the Incoming Orders screen
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => IncomingOrdersScreen()),
            );
          },
        ),
      ),
    );
  }

  // Function to play the custom sound
  Future<void> _playCustomSound() async {
    try {
      if (audioPlayer != null) {
        // Ensure your sound file is in assets/sounds/ and declared in pubspec.yaml
        await audioPlayer!.play(AssetSource('sounds/new_order_alert.mp3'));
        print('Playing custom sound...');
      }
    } catch (e) {
      print('Error playing sound: $e');
    }
  }

  // Modified logout function to use named route as originally intended
  void _logout(BuildContext context) async {
    await FirebaseAuth.instance.signOut();
    // Cancel the Firestore listener upon logout
    _orderSubscription?.cancel();
    // Navigate to the '/login' named route.
    Navigator.pushReplacementNamed(context, '/login');
  }

  @override
  Widget build(BuildContext context) {
    // Show a loading indicator until tailorId is fetched and listener starts
    if (_currentTailorId == null) {
      return Scaffold(
        appBar: AppBar(
          title: Text("Tailor Dashboard"),
          backgroundColor: Colors.cyan,
        ),
        body: const Center(
          child: CircularProgressIndicator(color: Colors.cyan),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text("Tailor Dashboard"),
        backgroundColor: Colors.cyan,
      ),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: <Widget>[
            const DrawerHeader(
              decoration: BoxDecoration(color: Colors.cyan),
              child: Text(
                'Smart Tailoring',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontStyle: FontStyle.italic,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.home),
              title: const Text('Home'),
              onTap: () {
                Navigator.pop(context); // Close drawer
              },
            ),
            ListTile(
              leading: const Icon(Icons.person),
              title: const Text('Profile'),
              onTap: () {
                Navigator.pop(context); // Close drawer first
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => ProfileScreen()),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.logout, color: Colors.red),
              title: const Text('Logout'),
              onTap: () => _logout(context),
            ),
          ],
        ),
      ),
      body: Container(
        color: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 20.0),
        child: LayoutBuilder(
          builder: (context, constraints) {
            int crossAxisCount = 2; // Default for phones

            if (constraints.maxWidth > 600) {
              crossAxisCount = 3; // For tablets
            }
            if (constraints.maxWidth > 900) {
              crossAxisCount = 4; // For larger tablets/web
            }

            double horizontalPadding = 16.0;
            double itemSpacing = 16.0;
            double totalHorizontalSpaceConsumed =
                (crossAxisCount - 1) * itemSpacing + 2 * horizontalPadding;

            double itemWidth =
                (constraints.maxWidth - totalHorizontalSpaceConsumed) /
                crossAxisCount;

            double desiredContentHeight = 110.0;

            double itemPaddingVertical = 12.0;
            double itemHeight =
                desiredContentHeight + (2 * itemPaddingVertical);

            double calculatedChildAspectRatio = itemWidth / itemHeight;

            return GridView.count(
              crossAxisCount: crossAxisCount,
              crossAxisSpacing: itemSpacing,
              mainAxisSpacing: 16.0,
              childAspectRatio:
                  calculatedChildAspectRatio > 0
                      ? calculatedChildAspectRatio
                      : 1.0,
              children: [
                _buildDashboardItem(
                  context,
                  imagePath: 'assets/icons/incoming.png', // Corrected path
                  label: 'Incoming Orders',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => IncomingOrdersScreen()),
                    );
                  },
                  itemWidth: itemWidth,
                ),
                _buildDashboardItem(
                  context,
                  imagePath: 'assets/icons/completed.png', // Corrected path
                  label: 'Completed Orders',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => CompletedOrdersScreen(),
                      ), // Ensure this screen exists
                    );
                  },
                  itemWidth: itemWidth,
                ),
                _buildDashboardItem(
                  context,
                  imagePath: 'assets/icons/status.png', // Corrected path
                  label: 'Update Status',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => UpdateStatusScreen(),
                      ), // Ensure this screen exists
                    );
                  },
                  itemWidth: itemWidth,
                ),
                _buildDashboardItem(
                  context,
                  imagePath:
                      'assets/icons/appointment_screen_tailor.png', // Corrected path
                  label: 'Appointments',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => AppointmentsScreen(),
                      ), // Ensure this screen exists
                    );
                  },
                  itemWidth: itemWidth,
                ),
                _buildDashboardItem(
                  context,
                  imagePath:
                      'assets/icons/tailor_profile.png', // Corrected path
                  label: 'Profile',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ProfileScreen(),
                      ), // Ensure this screen exists
                    );
                  },
                  itemWidth: itemWidth,
                ),
                _buildDashboardItem(
                  context,
                  imagePath: 'assets/icons/logout.png', // Corrected path
                  label: 'Logout',
                  onTap: () => _logout(context),
                  itemWidth: itemWidth,
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  // Your _buildDashboardItem helper function remains the same
  Widget _buildDashboardItem(
    BuildContext context, {
    required String imagePath,
    required String label,
    required VoidCallback onTap,
    required double itemWidth,
  }) {
    double responsiveIconSize = itemWidth * 0.5;
    if (responsiveIconSize > 90) {
      responsiveIconSize = 90;
    }
    if (responsiveIconSize < 60) {
      responsiveIconSize = 60;
    }

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.cyan,
          borderRadius: BorderRadius.circular(16),
        ),
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset(
              imagePath,
              width: responsiveIconSize,
              height: responsiveIconSize,
              fit: BoxFit.contain,
            ),
            const SizedBox(height: 8),
            Flexible(
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _orderSubscription
        ?.cancel(); // Cancel the Firestore subscription when widget is disposed
    audioPlayer?.dispose(); // Dispose audio player
    super.dispose();
  }
}
