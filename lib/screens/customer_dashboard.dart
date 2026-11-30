import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

// Import other screens
import 'tailors_list_screen.dart';
import 'profile_screen.dart';
import 'order_list_screen.dart';
import 'appointment_booking_screen.dart';
import 'login_screen.dart';
import 'fabrics_screen.dart';
import 'Order_Tracker_Screen.dart';
import 'appointment_status_screen.dart';

class CustomerDashboard extends StatelessWidget {
  const CustomerDashboard({super.key});

  void _logout(BuildContext context) async {
    await FirebaseAuth.instance.signOut();
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.cyan,
        title: const Text("Customer Dashboard"),
      ),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            const DrawerHeader(
              decoration: BoxDecoration(color: Colors.cyan),
              child: Text(
                'Smart Tailoring',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.home),
              title: const Text('Home'),
              onTap: () => Navigator.pop(context),
            ),
            ListTile(
              leading: const Icon(Icons.person),
              title: const Text('Profile'),
              onTap: () {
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
              crossAxisCount = 3; // Example breakpoint for tablets
            }
            if (constraints.maxWidth > 900) {
              crossAxisCount = 4; // Example breakpoint for larger tablets/web
            }

            double horizontalPadding =
                16.0; // Left/right padding of the Container
            double itemSpacing = 16.0; // crossAxisSpacing
            double totalHorizontalSpaceConsumedBySpacingAndPadding =
                (crossAxisCount - 1) * itemSpacing + 2 * horizontalPadding;

            double itemWidth =
                (constraints.maxWidth -
                    totalHorizontalSpaceConsumedBySpacingAndPadding) /
                crossAxisCount;

            // Define a base height for the content inside each grid item.
            // This is a crucial value for controlling the overall aspect ratio.
            // Aim for a height that accommodates the icon and text well.
            double desiredContentHeight =
                110.0; // Adjusted for a typical "standard" item feel

            // Calculate item height considering padding within the item
            double itemPaddingVertical =
                12.0; // vertical padding inside _buildDashboardItem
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
                  imagePath: 'assets/icons/tailor_list.png',
                  label: "Tailors List",
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => TailorsListScreen()),
                    );
                  },
                  // Pass the calculated itemWidth to the item builder for responsive icon sizing
                  itemWidth: itemWidth,
                  desiredItemHeight:
                      itemHeight, // Pass the height for context if needed
                ),
                _buildDashboardItem(
                  context,
                  imagePath: 'assets/icons/my_profile.png',
                  label: "My Profile",
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => ProfileScreen()),
                    );
                  },
                  itemWidth: itemWidth,
                  desiredItemHeight: itemHeight,
                ),
                _buildDashboardItem(
                  context,
                  imagePath: 'assets/icons/order_list.png',
                  label: "My Orders",
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => OrderListScreen()),
                    );
                  },
                  itemWidth: itemWidth,
                  desiredItemHeight: itemHeight,
                ),
                _buildDashboardItem(
                  context,
                  imagePath: 'assets/icons/appointment_screen.png',
                  label: "Book Appointment",
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => AppointmentBookingScreen(),
                      ),
                    );
                  },
                  itemWidth: itemWidth,
                  desiredItemHeight: itemHeight,
                ),
                _buildDashboardItem(
                  context,
                  imagePath: 'assets/icons/fabrics_screen.png',
                  label: "Fabrics",
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => FabricsScreen()),
                    );
                  },
                  itemWidth: itemWidth,
                  desiredItemHeight: itemHeight,
                ),
                _buildDashboardItem(
                  context,
                  imagePath: 'assets/icons/order_tracker.png',
                  label: "Order Tracker",
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => OrderTrackerScreen()),
                    );
                  },
                  itemWidth: itemWidth,
                  desiredItemHeight: itemHeight,
                ),
                _buildDashboardItem(
                  context,
                  imagePath: 'assets/icons/appointment_status.png',
                  label: "Appointment Status",
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => AppointmentStatusScreen(),
                      ),
                    );
                  },
                  itemWidth: itemWidth,
                  desiredItemHeight: itemHeight,
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildDashboardItem(
    BuildContext context, {
    required String imagePath,
    required String label,
    required VoidCallback onTap,
    required double itemWidth, // Pass the calculated itemWidth
    required double
    desiredItemHeight, // Pass the calculated desired item height
  }) {
    double responsiveIconSize =
        itemWidth * 0.5; // Example: Icon takes 50% of the item's width
    if (responsiveIconSize > 90) {
      // Set a max size to prevent extremely large icons on huge screens
      responsiveIconSize = 90;
    }
    if (responsiveIconSize < 60) {
      // Set a min size to prevent extremely small icons on tiny screens
      responsiveIconSize = 60;
    }

    // also adjust font size based on itemWidth if needed, but 14 is often good.
    double responsiveFontSize = 14;
    // if (itemWidth < 120) {
    //   responsiveFontSize = 12;
    // }

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.cyan,
          borderRadius: BorderRadius.circular(16),
        ),
        padding: const EdgeInsets.all(12), // Padding within the item
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset(
              // Removed Flexible, as Image.asset with explicit size and fit already constrains it
              imagePath,
              width: responsiveIconSize,
              height: responsiveIconSize,
              fit: BoxFit.contain, // Ensures the image fits within its bounds
            ),
            const SizedBox(height: 8),
            Flexible(
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  // Changed to TextStyle to allow responsiveFontSize
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: responsiveFontSize,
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
}
