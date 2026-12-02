import 'package:flutter/material.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen>
    with TickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fadeAnimation;
  late final Animation<double> _scaleAnimation;
  late final Animation<Offset> _slideAnimation;

  static const Color midnight = Color(0xFF111827);
  static const Color gold = Color(0xFFC6A56B);
  static const Color ivory = Color(0xFFF5F1E8);

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );

    _fadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOut,
    );

    _scaleAnimation = Tween<double>(
      begin: 0.75,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutBack));

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.12),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: midnight,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 28,
                    vertical: 24,
                  ),
                  child: FadeTransition(
                    opacity: _fadeAnimation,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const SizedBox(height: 12),

                        // Brand header
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: gold.withOpacity(0.7),
                                ),
                                borderRadius: BorderRadius.circular(11),
                              ),
                              child: const Icon(
                                Icons.content_cut_rounded,
                                color: gold,
                                size: 19,
                              ),
                            ),
                            const SizedBox(width: 11),
                            const Text(
                              'STUDIO',
                              style: TextStyle(
                                color: ivory,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 4,
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 45),

                        // Animated logo
                        ScaleTransition(
                          scale: _scaleAnimation,
                          child: Container(
                            width: 190,
                            height: 190,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: const Color(0xFF1D2737),
                              border: Border.all(
                                color: gold.withOpacity(0.65),
                                width: 1.3,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: gold.withOpacity(0.12),
                                  blurRadius: 45,
                                  spreadRadius: 5,
                                ),
                              ],
                            ),
                            child: Center(
                              child: Container(
                                width: 145,
                                height: 145,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: gold.withOpacity(0.25),
                                  ),
                                ),
                                child: const Icon(
                                  Icons.content_cut_rounded,
                                  size: 76,
                                  color: gold,
                                ),
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 38),

                        // Main title
                        SlideTransition(
                          position: _slideAnimation,
                          child: Column(
                            children: [
                              const Text(
                                'SMART',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: ivory,
                                  fontSize: 37,
                                  fontWeight: FontWeight.w300,
                                  letterSpacing: 9,
                                ),
                              ),
                              const SizedBox(height: 3),
                              const Text(
                                'TAILORING',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: gold,
                                  fontSize: 27,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 5,
                                ),
                              ),

                              const SizedBox(height: 18),

                              Container(width: 55, height: 1, color: gold),

                              const SizedBox(height: 18),

                              const Text(
                                'Your Style. Our Stitch.',
                                style: TextStyle(
                                  color: Color(0xFFD0C8B8),
                                  fontSize: 15,
                                  fontStyle: FontStyle.italic,
                                  letterSpacing: 0.7,
                                ),
                              ),

                              const SizedBox(height: 12),

                              const Text(
                                'A smarter way to create your perfect fit.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Color(0xFF98A2B3),
                                  fontSize: 13,
                                  height: 1.5,
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 45),

                        // Action buttons
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SizedBox(
                              height: 56,
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: gold,
                                  foregroundColor: midnight,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                ),
                                onPressed: () {
                                  Navigator.pushNamed(context, '/signup');
                                },
                                child: const Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      'GET STARTED',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 1.5,
                                      ),
                                    ),
                                    SizedBox(width: 10),
                                    Icon(Icons.arrow_forward_rounded, size: 19),
                                  ],
                                ),
                              ),
                            ),

                            const SizedBox(height: 14),

                            SizedBox(
                              height: 54,
                              child: OutlinedButton(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: ivory,
                                  side: BorderSide(
                                    color: gold.withOpacity(0.65),
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                ),
                                onPressed: () {
                                  Navigator.pushNamed(context, '/login');
                                },
                                child: const Text(
                                  'I ALREADY HAVE AN ACCOUNT',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 1,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 30),

                        const Text(
                          'CRAFTED WITH PRECISION  •  DESIGNED FOR YOU',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Color(0xFF667085),
                            fontSize: 9,
                            letterSpacing: 1.4,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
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
}
