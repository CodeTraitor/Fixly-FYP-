import 'package:flutter/material.dart';
import '../../widgets/fixly_brand.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({
    super.key,
    required this.onContinue,
    this.isLoggedIn = false,
  });
  final VoidCallback onContinue;
  final bool isLoggedIn;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );

    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        if (mounted) widget.onContinue();
      }
    });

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
      backgroundColor: const Color(0xFF0D1E16),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Photo Section with Road & Foliage
          Expanded(
            flex: 6,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.network(
                  'https://images.unsplash.com/photo-1506744038136-46273834b3fb?auto=format&fit=crop&w=1200&q=80',
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0xFF1E3F30), Color(0xFF0D1E16)],
                      ),
                    ),
                  ),
                ),
                // Dark Gradient Overlay matching reference design
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.35),
                        Colors.black.withValues(alpha: 0.20),
                        const Color(0xFF0D1E16),
                      ],
                      stops: const [0.0, 0.6, 1.0],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Thin Accent Divider
          Container(
            height: 2.0,
            width: double.infinity,
            color: const Color(0xFFD3EE48),
          ),

          // Bottom Dark Panel with Logo & Headline
          Expanded(
            flex: 5,
            child: Container(
              color: const Color(0xFF0D1E16),
              padding: const EdgeInsets.fromLTRB(28, 28, 28, 36),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Logo + App Name
                  const Row(
                    children: [
                      RoadLogoIcon(size: 60),
                      SizedBox(width: 14),
                      Text(
                        'Fixly',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 38,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -1.0,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 32),

                  // Main Tagline
                  const Text(
                    'Civic reporting,',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 34,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.8,
                      height: 1.15,
                    ),
                  ),
                  const Text(
                    'on the road.',
                    style: TextStyle(
                      color: Color(0xFFD3EE48), // Lime Green
                      fontSize: 34,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.8,
                      height: 1.15,
                    ),
                  ),

                  const Spacer(),

                  // Animated Progress Indicator Bar
                  AnimatedBuilder(
                    animation: _controller,
                    builder: (context, child) {
                      return ClipRRect(
                        borderRadius: BorderRadius.circular(3),
                        child: Container(
                          height: 4,
                          width: double.infinity,
                          color: const Color(0xFF1E3A2E), // Dark Track
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: FractionallySizedBox(
                              widthFactor: _controller.value,
                              child: Container(
                                color: const Color(0xFFD3EE48), // Lime Active Fill
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
