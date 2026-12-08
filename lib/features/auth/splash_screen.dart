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

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _checkNavigation();
  }

  @override
  void didUpdateWidget(SplashScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isLoggedIn && !oldWidget.isLoggedIn) {
      _checkNavigation();
    }
  }

  void _checkNavigation() {
    if (widget.isLoggedIn) {
      Future.delayed(const Duration(milliseconds: 2000), () {
        if (mounted) widget.onContinue();
      });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Container(
      decoration: const BoxDecoration(gradient: LinearGradient(
        begin: Alignment.topLeft, end: Alignment.bottomRight,
        colors: [Color(0xFF386BF0), Color(0xFF173F96), Color(0xFF0C244D)],
      )),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
          child: Column(children: [
            const Spacer(),
            const Center(child: FixlyBrand(light: true, large: true)),
            const Spacer(),
            if (!widget.isLoggedIn) ...[
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: const Color(0xFF1A499F),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: widget.onContinue,
                  child: const Text('Get started  →', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ] else ...[
              const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
              ),
            ],
          ]),
        ),
      ),
    ),
  );
}
