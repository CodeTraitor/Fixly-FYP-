import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../core/palette.dart';
import '../../features/camera/camera_page.dart';
import '../../features/camera/report_review_page.dart';
import '../../features/reports/reports_page.dart';
import '../../models/fixly_report.dart';
import '../../models/fixly_user.dart';
import '../../widgets/fixly_brand.dart';

class CitizenShell extends StatefulWidget {
  const CitizenShell({super.key, required this.user, required this.onLogout});
  final FixlyUser user;
  final Future<void> Function() onLogout;

  @override
  State<CitizenShell> createState() => _CitizenShellState();
}

class _CitizenShellState extends State<CitizenShell> {
  int _tab = 0;
  PermissionStatus? _cameraPermission;
  bool _askedCamera = false;
  int _refresh = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _requestInitialCameraPermission());
  }

  Future<void> _requestInitialCameraPermission() async {
    if (_askedCamera || !mounted) return;
    _askedCamera = true;
    final status = await Permission.camera.request();
    if (!mounted) return;
    setState(() => _cameraPermission = status);
  }

  Future<void> _capture() async {
    final result = await Navigator.push<CapturedImage>(context,
      MaterialPageRoute(builder: (pageContext) => CameraPage(
        onCaptured:(capture) => Navigator.pop(pageContext, capture),
      )));
    if (!mounted || result == null) return;
    await _review(result);
  }

  Future<void> _captureDashcam() async {
    final result = await Navigator.push<CapturedImage>(context,
      MaterialPageRoute(builder: (pageContext) => CameraPage(
        isDashcamMode: true,
        onCaptured:(capture) => Navigator.pop(pageContext, capture),
      )));
    if (!mounted || result == null) return;
    await _review(result);
  }

  Future<void> _upload() async {
    try {
      final picked = await ImagePicker().pickImage(source: ImageSource.gallery,
        maxWidth:1800,imageQuality:85);
      if (!mounted || picked == null) return;
      await _review(CapturedImage(File(picked.path),CaptureSource.gallery));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Unable to select picture: $e')));
    }
  }

  Future<void> _review(CapturedImage capture) async {
    final report = await Navigator.push<FixlyReport>(context,
      MaterialPageRoute(builder: (_) => ReportReviewPage(user:widget.user,capture:capture)));
    if (!mounted || report == null) return;
    setState(() { _refresh++; _tab = 1; });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFF6F8F5),
    body: SafeArea(
      child: IndexedStack(
        index: _tab,
        children: [
          _home(),
          ReportsPage(key: ValueKey(_refresh), user: widget.user),
          _account(),
        ],
      ),
    ),
    bottomNavigationBar: NavigationBar(
      backgroundColor: Colors.white,
      elevation: 4,
      indicatorColor: const Color(0xFFE5F1E6),
      selectedIndex: _tab,
      onDestinationSelected: (i) => setState(() => _tab = i),
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.home_outlined),
          selectedIcon: Icon(Icons.home_rounded, color: Color(0xFF144D37)),
          label: 'Home',
        ),
        NavigationDestination(
          icon: Icon(Icons.description_outlined),
          selectedIcon: Icon(Icons.description_rounded, color: Color(0xFF144D37)),
          label: 'Reports',
        ),
        NavigationDestination(
          icon: Icon(Icons.person_outline),
          selectedIcon: Icon(Icons.person_rounded, color: Color(0xFF144D37)),
          label: 'Account',
        ),
      ],
    ),
  );

  Widget _home() => ListView(
    padding: const EdgeInsets.fromLTRB(22, 24, 22, 32),
    children: [
      // Top Brand Header
      const FixlyBrand(),
      const SizedBox(height: 24),

      // Headline Section
      const Text(
        'Make your city',
        style: TextStyle(
          fontSize: 34,
          fontWeight: FontWeight.w800,
          color: Color(0xFF0F241C),
          letterSpacing: -0.8,
          height: 1.1,
        ),
      ),
      const Text(
        'better',
        style: TextStyle(
          fontSize: 34,
          fontWeight: FontWeight.w800,
          color: Color(0xFF0F241C),
          letterSpacing: -0.8,
          height: 1.1,
        ),
      ),
      const SizedBox(height: 10),
      const Text(
        'Help your city find potholes as you drive.',
        style: TextStyle(
          color: Color(0xFF6B7C73),
          fontSize: 15,
          height: 1.4,
        ),
      ),
      const SizedBox(height: 24),

      // Featured Dashcam Card
      ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Container(
          color: const Color(0xFF0D1E16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Photo Header with Road & Pothole
              Stack(
                children: [
                  Image.network(
                    'https://images.unsplash.com/photo-1515162816999-a0c47dc192f7?auto=format&fit=crop&w=1000&q=80',
                    height: 195,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      height: 195,
                      color: const Color(0xFF1E3F30),
                      child: const Center(
                        child: Icon(Icons.directions_car_filled_outlined, size: 50, color: Colors.white54),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 14,
                    left: 14,
                    child: RoadLogoIcon(size: 38),
                  ),
                ],
              ),

              // Text Content & Action Button
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Dashcam',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Automatically detect and save potholes with GPS.',
                      style: TextStyle(
                        color: Color(0xFFB5C6BD),
                        fontSize: 14,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFFD3EE48), // Lime Green
                          foregroundColor: const Color(0xFF0F241C),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                        ),
                        onPressed: _captureDashcam,
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            RoadLogoIcon(size: 24, dark: true),
                            SizedBox(width: 10),
                            Text('Start dashcam'),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),

      const SizedBox(height: 30),

      // Report with a Photo Section
      const Text(
        'Report with a photo',
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w800,
          color: Color(0xFF0F241C),
        ),
      ),
      const SizedBox(height: 14),

      Row(
        children: [
          // Use Camera Card
          Expanded(
            child: _photoOptionCard(
              icon: Icons.camera_alt_outlined,
              title: 'Use camera',
              onTap: _capture,
            ),
          ),
          const SizedBox(width: 14),
          // Upload Photo Card
          Expanded(
            child: _photoOptionCard(
              icon: Icons.photo_library_outlined,
              title: 'Upload photo',
              onTap: _upload,
            ),
          ),
        ],
      ),

      const SizedBox(height: 20),

      if (_cameraPermission != null && !_cameraPermission!.isGranted)
        Card(
          elevation: 0,
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: Color(0xFFE0E7E0)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                const Icon(Icons.camera_alt_outlined, color: FixlyColors.amber),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Camera permission is off. You can use Upload photo or enable access in Android settings.',
                    style: TextStyle(fontSize: 12, color: Color(0xFF0F241C)),
                  ),
                ),
                TextButton(
                  onPressed: openAppSettings,
                  child: const Text('Settings', style: TextStyle(color: Color(0xFF144D37), fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
        ),
    ],
  );

  Widget _photoOptionCard({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE0E7E0)),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 28, color: const Color(0xFF144D37)),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                        color: Color(0xFF0F241C),
                      ),
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded, color: Color(0xFF6B7C73), size: 22),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _account() => ListView(
    padding: const EdgeInsets.all(24),
    children: [
      const Text(
        'Your Account',
        style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: Color(0xFF0F241C)),
      ),
      const SizedBox(height: 20),
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFE0E7E0)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: const Color(0xFFE8F0FF),
                  child: Text(
                    widget.user.name.isEmpty ? 'C' : widget.user.name[0].toUpperCase(),
                    style: const TextStyle(color: FixlyColors.blue, fontWeight: FontWeight.w800, fontSize: 20),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(widget.user.name, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 4),
                      Text(widget.user.email, style: const TextStyle(color: Color(0xFF6B7C73))),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Chip(
              avatar: Icon(Icons.person_outline, size: 18, color: Color(0xFF144D37)),
              label: Text('Citizen account', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
              backgroundColor: Color(0xFFEBF4EC),
            ),
          ],
        ),
      ),
      const SizedBox(height: 24),
      SizedBox(
        width: double.infinity,
        height: 52,
        child: OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            foregroundColor: Colors.redAccent,
            side: const BorderSide(color: Colors.redAccent),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
          onPressed: widget.onLogout,
          icon: const Icon(Icons.logout),
          label: const Text('Sign out', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
        ),
      ),
    ],
  );
}
