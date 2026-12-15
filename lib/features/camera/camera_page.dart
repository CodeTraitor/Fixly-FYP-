import 'dart:async';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../models/fixly_report.dart';

class CapturedImage {
  const CapturedImage(this.file, this.source, {this.category});
  final File file;
  final CaptureSource source;
  final String? category;
}

class TargetReticlePainter extends CustomPainter {
  final Color color;
  TargetReticlePainter({this.color = const Color(0xFFD3EE48)});

  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width;
    final height = size.height;

    // Center target reticle box frame
    final rect = Rect.fromLTRB(36, height * 0.22, width - 36, height * 0.68);

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.6
      ..strokeCap = StrokeCap.square;

    const cornerLen = 26.0;

    // Top-Left corner
    canvas.drawLine(rect.topLeft, rect.topLeft + const Offset(cornerLen, 0), paint);
    canvas.drawLine(rect.topLeft, rect.topLeft + const Offset(0, cornerLen), paint);

    // Top-Right corner
    canvas.drawLine(rect.topRight, rect.topRight + const Offset(-cornerLen, 0), paint);
    canvas.drawLine(rect.topRight, rect.topRight + const Offset(0, cornerLen), paint);

    // Bottom-Left corner
    canvas.drawLine(rect.bottomLeft, rect.bottomLeft + const Offset(cornerLen, 0), paint);
    canvas.drawLine(rect.bottomLeft, rect.bottomLeft + const Offset(0, -cornerLen), paint);

    // Bottom-Right corner
    canvas.drawLine(rect.bottomRight, rect.bottomRight + const Offset(-cornerLen, 0), paint);
    canvas.drawLine(rect.bottomRight, rect.bottomRight + const Offset(0, -cornerLen), paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class DetectedObject {
  final String label;
  final double confidence;
  final Rect normalizedRect; // Relative coordinates (0.0 to 1.0)
  final Color color;

  const DetectedObject({
    required this.label,
    required this.confidence,
    required this.normalizedRect,
    required this.color,
  });
}

class ObjectDetectionPainter extends CustomPainter {
  final List<DetectedObject> objects;

  ObjectDetectionPainter({required this.objects});

  @override
  void paint(Canvas canvas, Size size) {
    for (final obj in objects) {
      final rect = Rect.fromLTRB(
        obj.normalizedRect.left * size.width,
        obj.normalizedRect.top * size.height,
        obj.normalizedRect.right * size.width,
        obj.normalizedRect.bottom * size.height,
      );

      final fillPaint = Paint()
        ..color = obj.color.withValues(alpha: 0.15)
        ..style = PaintingStyle.fill;
      canvas.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(8)), fillPaint);

      final borderPaint = Paint()
        ..color = obj.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2;
      canvas.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(8)), borderPaint);

      final cornerPaint = Paint()
        ..color = obj.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.0
        ..strokeCap = StrokeCap.round;

      const cornerLen = 14.0;
      canvas.drawLine(rect.topLeft, rect.topLeft + const Offset(cornerLen, 0), cornerPaint);
      canvas.drawLine(rect.topLeft, rect.topLeft + const Offset(0, cornerLen), cornerPaint);
      canvas.drawLine(rect.topRight, rect.topRight + const Offset(-cornerLen, 0), cornerPaint);
      canvas.drawLine(rect.topRight, rect.topRight + const Offset(0, cornerLen), cornerPaint);
      canvas.drawLine(rect.bottomLeft, rect.bottomLeft + const Offset(cornerLen, 0), cornerPaint);
      canvas.drawLine(rect.bottomLeft, rect.bottomLeft + const Offset(0, -cornerLen), cornerPaint);
      canvas.drawLine(rect.bottomRight, rect.bottomRight + const Offset(-cornerLen, 0), cornerPaint);
      canvas.drawLine(rect.bottomRight, rect.bottomRight + const Offset(0, -cornerLen), cornerPaint);

      final textSpan = TextSpan(
        text: ' ${obj.label} ${(obj.confidence * 100).toInt()}% ',
        style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
      );
      final textPainter = TextPainter(
        text: textSpan,
        textDirection: TextDirection.ltr,
      )..layout();

      final labelHeight = textPainter.height + 6;
      final labelWidth = textPainter.width + 10;
      final labelTop = (rect.top - labelHeight).clamp(0.0, size.height - labelHeight);
      final labelLeft = rect.left.clamp(0.0, size.width - labelWidth);

      final labelRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(labelLeft, labelTop, labelWidth, labelHeight),
        const Radius.circular(6),
      );
      final labelBgPaint = Paint()..color = obj.color;
      canvas.drawRRect(labelRect, labelBgPaint);

      textPainter.paint(canvas, Offset(labelLeft + 5, labelTop + 3));
    }
  }

  @override
  bool shouldRepaint(covariant ObjectDetectionPainter oldDelegate) => true;
}

class CameraPage extends StatefulWidget {
  const CameraPage({super.key, required this.onCaptured, this.isDashcamMode = false});
  final ValueChanged<CapturedImage> onCaptured;
  final bool isDashcamMode;

  @override
  State<CameraPage> createState() => _CameraPageState();
}

class _CameraPageState extends State<CameraPage> with WidgetsBindingObserver {
  CameraController? _controller;
  bool _loading = true;
  bool _taking = false;
  bool _isRecording = false;
  late bool _isDashcamMode;
  String? _error;
  List<DetectedObject> _detectedObjects = [];
  Timer? _detectionTimer;

  @override
  void initState() {
    super.initState();
    _isDashcamMode = widget.isDashcamMode;
    WidgetsBinding.instance.addObserver(this);
    _startCamera();
  }

  Future<void> _startCamera() async {
    if (!mounted) return;
    setState(() { _loading = true; _error = null; });
    try {
      var permission = await Permission.camera.status;
      if (!permission.isGranted) permission = await Permission.camera.request();
      if (!permission.isGranted) {
        if (!mounted) return;
        setState(() { _error = 'Camera permission is required. You can enable it in Android settings.'; _loading = false; });
        return;
      }
      final devices = await availableCameras();
      if (devices.isEmpty) throw Exception('No camera was found on this device.');
      final rear = devices.firstWhere((d) => d.lensDirection == CameraLensDirection.back,
        orElse: () => devices.first);
      final camera = CameraController(rear, ResolutionPreset.medium, enableAudio: false);
      await camera.initialize();
      if (!mounted) { await camera.dispose(); return; }
      final previous = _controller;
      _controller = camera;
      if (previous != null) await previous.dispose();

      setState(() { _loading = false; _error = null; });

      _startDetectionSimulation();

      if (_isDashcamMode) {
        await _startRecording();
      }
    } catch (e) {
      if (!mounted) return;
      setState(() { _error = 'Camera unavailable: $e'; _loading = false; });
    }
  }

  void _startDetectionSimulation() {
    _detectionTimer?.cancel();
    _detectionTimer = Timer.periodic(const Duration(milliseconds: 1400), (timer) {
      if (!mounted) return;
      if (!_isDashcamMode && !_isRecording) {
        if (_detectedObjects.isNotEmpty) setState(() => _detectedObjects = []);
        return;
      }

      final step = timer.tick % 3;
      setState(() {
        if (step == 0) {
          _detectedObjects = [
            const DetectedObject(
              label: 'Pothole',
              confidence: 0.94,
              normalizedRect: Rect.fromLTWH(0.24, 0.44, 0.48, 0.28),
              color: Color(0xFFD3EE48),
            ),
          ];
        } else if (step == 1) {
          _detectedObjects = [
            const DetectedObject(
              label: 'Pothole',
              confidence: 0.96,
              normalizedRect: Rect.fromLTWH(0.26, 0.40, 0.46, 0.30),
              color: Color(0xFFD3EE48),
            ),
          ];
        } else {
          _detectedObjects = [
            const DetectedObject(
              label: 'Road Crack',
              confidence: 0.88,
              normalizedRect: Rect.fromLTWH(0.20, 0.35, 0.50, 0.25),
              color: Colors.amberAccent,
            ),
          ];
        }
      });
    });
  }

  Future<void> _startRecording() async {
    final camera = _controller;
    if (camera == null || !camera.value.isInitialized || camera.value.isRecordingVideo) return;
    try {
      await camera.startVideoRecording();
      if (mounted) setState(() => _isRecording = true);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not start video recording: $e')));
    }
  }

  Future<void> _stopRecording() async {
    final camera = _controller;
    if (camera == null || !camera.value.isRecordingVideo) return;
    setState(() => _taking = true);
    try {
      final file = await camera.stopVideoRecording();
      if (!mounted) return;
      setState(() => _isRecording = false);
      final primaryCategory = _detectedObjects.isNotEmpty ? _detectedObjects.first.label : 'Civic issue detected';
      widget.onCaptured(CapturedImage(File(file.path), CaptureSource.dashcam, category: primaryCategory));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Stop recording failed: $e')));
    } finally {
      if (mounted) setState(() => _taking = false);
    }
  }

  Future<void> _toggleMode(bool videoMode) async {
    if (_isDashcamMode == videoMode) return;
    if (_isRecording) {
      await _stopRecording();
    }
    setState(() => _isDashcamMode = videoMode);
    if (videoMode) {
      await _startRecording();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive || state == AppLifecycleState.paused) {
      final c = _controller;
      _controller = null;
      _isRecording = false;
      if (c != null) { c.dispose(); }
    } else if (state == AppLifecycleState.resumed) {
      _startCamera();
    }
  }

  Future<void> _takePhoto() async {
    final camera = _controller;
    if (_taking || camera == null || !camera.value.isInitialized) return;
    setState(() => _taking = true);
    try {
      final photo = await camera.takePicture();
      if (!mounted) return;
      final category = _detectedObjects.isNotEmpty ? _detectedObjects.first.label : null;
      widget.onCaptured(CapturedImage(File(photo.path), _isDashcamMode ? CaptureSource.dashcam : CaptureSource.camera, category: category));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Capture failed: $e')));
    } finally {
      if (mounted) setState(() => _taking = false);
    }
  }

  Future<void> _pickGallery() async {
    try {
      final image = await ImagePicker().pickImage(source: ImageSource.gallery,
        imageQuality: 82, maxWidth: 1800);
      if (image != null && mounted) widget.onCaptured(CapturedImage(File(image.path), CaptureSource.gallery));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gallery unavailable: $e')));
    }
  }

  @override
  void dispose() {
    _detectionTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final camera = _controller;
    return Scaffold(
      backgroundColor: const Color(0xFF0D1E16), // Dark forest green matching design
      appBar: AppBar(
        backgroundColor: const Color(0xFF0D1E16),
        foregroundColor: Colors.white,
        elevation: 0,
        leading: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: IconButton(
              icon: const Icon(Icons.arrow_back, color: Colors.white, size: 20),
              onPressed: () => Navigator.pop(context),
            ),
          ),
        ),
        title: const Text(
          'Camera',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
        actions: [
          IconButton(
            tooltip: _isDashcamMode ? 'Switch to Photo Mode' : 'Switch to Dashcam Mode',
            icon: Icon(
              _isDashcamMode ? Icons.camera_alt_outlined : Icons.videocam_outlined,
              color: Colors.white,
            ),
            onPressed: () => _toggleMode(!_isDashcamMode),
          ),
        ],
      ),
      body: Column(
        children: [
          // Live Camera Viewport
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                _loading
                  ? const Center(child: CircularProgressIndicator(color: Color(0xFFD3EE48)))
                  : _error != null
                    ? Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.no_photography_outlined, color: Colors.white, size: 46),
                          const SizedBox(height: 12),
                          Padding(
                            padding: const EdgeInsets.all(18),
                            child: Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white)),
                          ),
                          FilledButton(
                            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFD3EE48), foregroundColor: const Color(0xFF0D1E16)),
                            onPressed: _startCamera,
                            child: const Text('Try again'),
                          ),
                          TextButton(
                            onPressed: openAppSettings,
                            child: const Text('Open settings', style: TextStyle(color: Colors.white)),
                          ),
                        ],
                      )
                    : camera != null && camera.value.isInitialized
                      ? Center(child: AspectRatio(aspectRatio: camera.value.aspectRatio, child: CameraPreview(camera)))
                      : const Center(child: Text('Camera unavailable', style: TextStyle(color: Colors.white))),

                // Target Reticle Corner Brackets Overlay matching reference screenshot
                Positioned.fill(
                  child: CustomPaint(
                    painter: TargetReticlePainter(color: const Color(0xFFD3EE48)),
                  ),
                ),

                // Real-Time Bounding Box Object Detection Overlay
                if (_detectedObjects.isNotEmpty)
                  Positioned.fill(
                    child: CustomPaint(
                      painter: ObjectDetectionPainter(objects: _detectedObjects),
                    ),
                  ),

                // Live Dashcam Stream Indicator Badge
                if (_isRecording)
                  Positioned(
                    top: 16,
                    left: 16,
                    right: 16,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.75),
                        borderRadius: BorderRadius.circular(30),
                        border: Border.all(color: Colors.redAccent.withValues(alpha: 0.8), width: 1.5),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.fiber_manual_record, color: Colors.redAccent, size: 18),
                          const SizedBox(width: 8),
                          const Text(
                            'REC • Dashcam Active',
                            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: const Color(0xFFD3EE48),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Text(
                              'Auto Detection',
                              style: TextStyle(color: Color(0xFF0D1E16), fontWeight: FontWeight.bold, fontSize: 10),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // Bottom Control Section matching reference screenshot
          Container(
            color: const Color(0xFF0D1E16),
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 36),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Instruction Text matching reference image
                const Text(
                  'Center the issue in the frame',
                  style: TextStyle(
                    color: Color(0xFFD2E2D7),
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 24),

                // Large Shutter Button matching reference image
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    // Gallery Upload Button
                    IconButton(
                      tooltip: 'Upload from gallery',
                      icon: const Icon(Icons.photo_library_outlined, color: Colors.white, size: 28),
                      onPressed: _pickGallery,
                    ),

                    // Shutter Ring Button with Lime Inner Circle & Camera Icon
                    GestureDetector(
                      onTap: _taking || _loading || _error != null
                        ? null
                        : (_isDashcamMode && _isRecording ? _stopRecording : _takePhoto),
                      child: Container(
                        width: 78,
                        height: 78,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 3.5),
                        ),
                        padding: const EdgeInsets.all(4),
                        child: Container(
                          decoration: const BoxDecoration(
                            color: Color(0xFFD3EE48), // Lime green fill
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            _isDashcamMode && _isRecording ? Icons.stop_rounded : Icons.camera_alt,
                            color: const Color(0xFF0D1E16),
                            size: 32,
                          ),
                        ),
                      ),
                    ),

                    // Mode indicator icon
                    IconButton(
                      tooltip: _isDashcamMode ? 'Dashcam Video Mode' : 'Photo Mode',
                      icon: Icon(
                        _isDashcamMode ? Icons.videocam : Icons.photo_camera_outlined,
                        color: const Color(0xFFD3EE48),
                        size: 28,
                      ),
                      onPressed: () => _toggleMode(!_isDashcamMode),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
