import 'package:flutter/material.dart';
import '../../widgets/fixly_brand.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key, required this.onContinue});
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Container(
      decoration: const BoxDecoration(gradient: LinearGradient(
        begin: Alignment.topLeft, end: Alignment.bottomRight,
        colors: [Color(0xFF386BF0), Color(0xFF173F96), Color(0xFF0C244D)],
      )),
      child: SafeArea(child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
        child: Column(children: [
          const Spacer(flex: 2),
          const FixlyBrand(light: true, large: true),
          const SizedBox(height: 32),
          const Text('Make your city better', textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.w800,
              letterSpacing: -1.3, height: 1.15)),
          const SizedBox(height: 17),
          const Text('Detect civic problems through your camera. Help your community stay clean, safe and connected.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Color(0xFFD6E4FF), height: 1.6, fontSize: 15)),
          const Spacer(flex: 3),
          SizedBox(width: double.infinity, child: FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: const Color(0xFF1A499F)),
            onPressed: onContinue,
            child: const Text('Get started  →'),
          )),
          const SizedBox(height: 16),
          const Text('Citizen and field employee access',
            style: TextStyle(color: Color(0xFFBED2F9), fontSize: 12)),
        ]),
      )),
    ),
  );
}
