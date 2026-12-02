import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

// Existing Screen Imports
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

  // Luxury Theme Colors
  static const Color midnight = Color(0xFF111827);
  static const Color champagne = Color(0xFFC6A56B);
  static const Color ivory = Color(0xFFF5F1E8);
  static const Color olive = Color(0xFF26352F);
  static const Color muted = Color(0xFF667085);

  // LOGOUT
  Future<void> _logout(BuildContext context) async {
    try {
      await FirebaseAuth.instance.signOut();

      if (!context.mounted) return;

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => LoginScreen()),
        (route) => false,
      );
    } catch (error) {
      debugPrint('Customer logout error: $error');

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Not logout Please try again.')),
      );
    }
  }

  // NAVIGATION
  void _openScreen(BuildContext context, Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  void _openDrawerScreen(BuildContext context, Widget screen) {
    Navigator.pop(context);
    _openScreen(context, screen);
  }

  // DASHBOARD
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ivory,

      appBar: AppBar(
        backgroundColor: midnight,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        title: const Text(
          'Customer Dashboard',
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
              _openScreen(context, ProfileScreen());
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

      drawer: _buildDrawer(context),

      // FULL PAGE SCROLL
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(18, 22, 18, 35),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1150),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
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
                    'Explore tailors, fabrics, orders and appointments.',
                    style: TextStyle(color: muted, fontSize: 14),
                  ),

                  const SizedBox(height: 22),

                  // RESPONSIVE DASHBOARD GRID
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
                            imagePath: 'assets/icons/tailor_list.png',
                            icon: Icons.people_outline,
                            label: 'Tailors List',
                            subtitle: 'Explore available tailors',
                            onTap: () {
                              _openScreen(context, TailorsListScreen());
                            },
                          ),

                          _buildDashboardItem(
                            width: itemWidth,
                            imagePath: 'assets/icons/my_profile.png',
                            icon: Icons.person_outline_rounded,
                            label: 'My Profile',
                            subtitle: 'View your account',
                            onTap: () {
                              _openScreen(context, ProfileScreen());
                            },
                          ),

                          _buildDashboardItem(
                            width: itemWidth,
                            imagePath: 'assets/icons/order_list.png',
                            icon: Icons.shopping_bag_outlined,
                            label: 'My Orders',
                            subtitle: 'View your orders',
                            onTap: () {
                              _openScreen(context, OrderListScreen());
                            },
                          ),

                          _buildDashboardItem(
                            width: itemWidth,
                            imagePath: 'assets/icons/appointment_screen.png',
                            icon: Icons.calendar_month_outlined,
                            label: 'Book Appointment',
                            subtitle: 'Schedule a visit',
                            onTap: () {
                              _openScreen(context, AppointmentBookingScreen());
                            },
                          ),

                          _buildDashboardItem(
                            width: itemWidth,
                            imagePath: 'assets/icons/fabrics_screen.png',
                            icon: Icons.texture_outlined,
                            label: 'Fabrics',
                            subtitle: 'Explore fabric collection',
                            onTap: () {
                              _openScreen(context, FabricsScreen());
                            },
                          ),

                          _buildDashboardItem(
                            width: itemWidth,
                            imagePath: 'assets/icons/order_tracker.png',
                            icon: Icons.local_shipping_outlined,
                            label: 'Order Tracker',
                            subtitle: 'Track your order',
                            onTap: () {
                              _openScreen(context, OrderTrackerScreen());
                            },
                          ),

                          _buildDashboardItem(
                            width: itemWidth,
                            imagePath: 'assets/icons/appointment_status.png',
                            icon: Icons.event_available_outlined,
                            label: 'Appointment Status',
                            subtitle: 'Check appointment details',
                            onTap: () {
                              _openScreen(context, AppointmentStatusScreen());
                            },
                          ),

                          _buildDashboardItem(
                            width: itemWidth,
                            imagePath: 'assets/icons/logout.png',
                            icon: Icons.logout_rounded,
                            label: 'Logout',
                            subtitle: 'Sign out of account',
                            onTap: () => _logout(context),
                            isLogout: true,
                          ),
                        ],
                      );
                    },
                  ),

                  const SizedBox(height: 32),

                  _buildFooter(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // WELCOME CARD - RESPONSIVE
  Widget _buildWelcomeCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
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
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isNarrow = constraints.maxWidth < 350;

          final content = Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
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
                  'Welcome',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 25,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 9),

                Text(
                  'Your personal space to explore tailoring services and manage your orders.',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.75),
                    fontSize: 13,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          );

          final logo = Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: champagne.withValues(alpha: 0.13),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: champagne.withValues(alpha: 0.65)),
            ),
            child: const Icon(
              Icons.content_cut_rounded,
              color: champagne,
              size: 31,
            ),
          );

          if (isNarrow) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                logo,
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
                const SizedBox(height: 12),
                const Text(
                  'Welcome',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 23,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 9),
                Text(
                  'Your personal space to explore tailoring services and manage your orders.',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.75),
                    fontSize: 13,
                    height: 1.5,
                  ),
                ),
              ],
            );
          }

          return Row(children: [content, const SizedBox(width: 12), logo]);
        },
      ),
    );
  }

  // DASHBOARD CARDS - OVERFLOW FIX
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
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(22),
          child: Container(
            constraints: const BoxConstraints(minHeight: 185),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 17),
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
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 66,
                  height: 66,
                  decoration: BoxDecoration(
                    color:
                        isLogout
                            ? const Color(0xFFFEF3F2)
                            : const Color(0xFFF7F2E8),
                    borderRadius: BorderRadius.circular(19),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Image.asset(
                      imagePath,
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) {
                        return Icon(icon, color: accent, size: 36);
                      },
                    ),
                  ),
                ),

                const SizedBox(height: 12),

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
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: muted,
                    fontSize: 11,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // DRAWER - FULL SCROLL SUPPORT
  Widget _buildDrawer(BuildContext context) {
    return Drawer(
      backgroundColor: ivory,
      child: SafeArea(
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(22, 30, 22, 28),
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
                      'Customer Workspace',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 21,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              _drawerItem(
                icon: Icons.home_outlined,
                title: 'Home',
                onTap: () => Navigator.pop(context),
              ),

              _drawerItem(
                icon: Icons.people_outline,
                title: 'Tailors List',
                onTap: () => _openDrawerScreen(context, TailorsListScreen()),
              ),

              _drawerItem(
                icon: Icons.shopping_bag_outlined,
                title: 'My Orders',
                onTap: () => _openDrawerScreen(context, OrderListScreen()),
              ),

              _drawerItem(
                icon: Icons.calendar_month_outlined,
                title: 'Book Appointment',
                onTap:
                    () =>
                        _openDrawerScreen(context, AppointmentBookingScreen()),
              ),

              _drawerItem(
                icon: Icons.texture_outlined,
                title: 'Fabrics',
                onTap: () => _openDrawerScreen(context, FabricsScreen()),
              ),

              _drawerItem(
                icon: Icons.local_shipping_outlined,
                title: 'Order Tracker',
                onTap: () => _openDrawerScreen(context, OrderTrackerScreen()),
              ),

              _drawerItem(
                icon: Icons.event_available_outlined,
                title: 'Appointment Status',
                onTap:
                    () => _openDrawerScreen(context, AppointmentStatusScreen()),
              ),

              _drawerItem(
                icon: Icons.person_outline_rounded,
                title: 'Profile',
                onTap: () => _openDrawerScreen(context, ProfileScreen()),
              ),

              const Divider(
                color: Color(0xFFEAE4D8),
                indent: 18,
                endIndent: 18,
              ),

              _drawerItem(
                icon: Icons.logout_rounded,
                title: 'Logout',
                iconColor: const Color(0xFFB42318),
                onTap: () => _logout(context),
              ),

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  // DRAWER ITEM
  Widget _drawerItem({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    Color iconColor = olive,
  }) {
    return ListTile(
      dense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 2),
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

  // FOOTER
  Widget _buildFooter() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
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
            'Premium Customer Experience',
            style: TextStyle(color: muted, fontSize: 12),
          ),
        ],
      ),
    );
  }
}
