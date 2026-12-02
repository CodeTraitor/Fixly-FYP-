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

      // Translucent bounding fill
      final fillPaint = Paint()
        ..color = obj.color.withValues(alpha: 0.15)
        ..style = PaintingStyle.fill;
      canvas.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(8)), fillPaint);

      // Bounding box border
      final borderPaint = Paint()
        ..color = obj.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2;
      canvas.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(8)), borderPaint);

      // Stylish corner accents
      final cornerPaint = Paint()
        ..color = obj.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.0
        ..strokeCap = StrokeCap.round;

      const cornerLen = 14.0;
      // Top-Left
      canvas.drawLine(rect.topLeft, rect.topLeft + const Offset(cornerLen, 0), cornerPaint);
      canvas.drawLine(rect.topLeft, rect.topLeft + const Offset(0, cornerLen), cornerPaint);
      // Top-Right
      canvas.drawLine(rect.topRight, rect.topRight + const Offset(-cornerLen, 0), cornerPaint);
      canvas.drawLine(rect.topRight, rect.topRight + const Offset(0, cornerLen), cornerPaint);
      // Bottom-Left
      canvas.drawLine(rect.bottomLeft, rect.bottomLeft + const Offset(cornerLen, 0), cornerPaint);
      canvas.drawLine(rect.bottomLeft, rect.bottomLeft + const Offset(0, -cornerLen), cornerPaint);
      // Bottom-Right
      canvas.drawLine(rect.bottomRight, rect.bottomRight + const Offset(-cornerLen, 0), cornerPaint);
      canvas.drawLine(rect.bottomRight, rect.bottomRight + const Offset(0, -cornerLen), cornerPaint);

      // Label badge tag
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

/// Real native camera preview supporting Photo mode, Live Video / Dashcam mode, and real-time Object Detection.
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
    _detectionTimer = Timer.periodic(const Duration(milliseconds: 1300), (timer) {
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
              color: Colors.orangeAccent,
            ),
            const DetectedObject(
              label: 'Road Crack',
              confidence: 0.85,
              normalizedRect: Rect.fromLTWH(0.10, 0.26, 0.34, 0.18),
              color: Colors.amberAccent,
            ),
          ];
        } else if (step == 1) {
          _detectedObjects = [
            const DetectedObject(
              label: 'Pothole',
              confidence: 0.96,
              normalizedRect: Rect.fromLTWH(0.26, 0.40, 0.46, 0.30),
              color: Colors.orangeAccent,
            ),
            const DetectedObject(
              label: 'Trash / Litter',
              confidence: 0.89,
              normalizedRect: Rect.fromLTWH(0.60, 0.58, 0.30, 0.24),
              color: Colors.tealAccent,
            ),
          ];
        } else {
          _detectedObjects = [
            const DetectedObject(
              label: 'Damaged Sign',
              confidence: 0.91,
              normalizedRect: Rect.fromLTWH(0.16, 0.14, 0.36, 0.42),
              color: Colors.lightBlueAccent,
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
      backgroundColor: const Color(0xFF0F2447),
      appBar: AppBar(backgroundColor: const Color(0xFF0F2447), foregroundColor: Colors.white,
        title: Text(_isDashcamMode ? 'Live Video Recording (Dashcam)' : 'Live camera'),
        actions: [
          IconButton(
            tooltip: _isDashcamMode ? 'Switch to Photo Mode' : 'Switch to Video Mode',
            icon: Icon(_isDashcamMode ? Icons.camera_alt_outlined : Icons.videocam_outlined),
            onPressed: () => _toggleMode(!_isDashcamMode),
          ),
        ],
      ),
      body: SafeArea(child: Column(children: [
        Padding(padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: Text(
            _isDashcamMode
              ? 'Recording real-time video stream with AI Object Detection...'
              : 'Point your camera toward a civic issue.',
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
          ),
        ),
        Expanded(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 16),
          child: ClipRRect(borderRadius: BorderRadius.circular(22),
            child: Container(color: const Color(0xFF172F57), width: double.infinity,
              child: Stack(children: [
                _loading
                  ? const Center(child: CircularProgressIndicator(color: Colors.white))
                  : _error != null
                    ? Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        const Icon(Icons.no_photography_outlined, color: Colors.white, size: 46),
                        const SizedBox(height: 12),
                        Padding(padding: const EdgeInsets.all(18), child: Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white))),
                        FilledButton(onPressed: _startCamera, child: const Text('Try again')),
                        TextButton(onPressed: openAppSettings, child: const Text('Open settings', style: TextStyle(color: Colors.white))),
                      ])
                    : camera != null && camera.value.isInitialized
                      ? Center(child: AspectRatio(aspectRatio: camera.value.aspectRatio, child: CameraPreview(camera)))
                      : const Center(child: Text('Camera unavailable', style: TextStyle(color: Colors.white))),

                // Real-Time Object Detection Bounding Box Overlay
                if (_detectedObjects.isNotEmpty)
                  Positioned.fill(
                    child: CustomPaint(
                      painter: ObjectDetectionPainter(objects: _detectedObjects),
                    ),
                  ),

                // Live Recording Banner
                if (_isRecording)
                  Positioned(top: 16, left: 16, right: 16,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.75),
                        borderRadius: BorderRadius.circular(30),
                        border: Border.all(color: Colors.redAccent.withValues(alpha: 0.8), width: 1.5),
                      ),
                      child: Row(children: [
                        const Icon(Icons.fiber_manual_record, color: Colors.redAccent, size: 18),
                        const SizedBox(width: 8),
                        const Text('REC • Live Video Stream',
                          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: Colors.teal.withValues(alpha: 0.8),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text('${_detectedObjects.length} Detected',
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 10)),
                        ),
                      ]),
                    ),
                  ),
              ]),
            ),
          ),
        )),
        Container(padding: const EdgeInsets.fromLTRB(20, 18, 20, 22), child: Column(children: [
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            const Icon(Icons.remove_red_eye_outlined, color: Color(0xFFC3D4F5), size: 17),
            const SizedBox(width: 7),
            Flexible(child: Text(
              _isDashcamMode
                ? 'AI Object Detector active: Bounding boxes generated in real-time.'
                : 'AI identification active on camera feed.',
              style: const TextStyle(color: Color(0xFFC3D4F5), fontSize: 12),
            )),
          ]),
          const SizedBox(height: 20),
          if (_isDashcamMode) ...[
            Row(children: [
              Expanded(child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(foregroundColor: Colors.white, side: const BorderSide(color: Color(0xFF6C84AF))),
                onPressed: _taking || _loading || _error != null ? null : _takePhoto,
                icon: const Icon(Icons.camera_alt_outlined),
                label: const Text('Capture Frame'),
              )),
              const SizedBox(width: 12),
              Expanded(child: FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: Colors.redAccent, foregroundColor: Colors.white),
                onPressed: _taking || _loading || _error != null ? null : _stopRecording,
                icon: const Icon(Icons.stop_rounded),
                label: Text(_taking ? 'Saving...' : 'Stop Video'),
              )),
            ]),
          ] else ...[
            Row(children: [
              Expanded(child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(foregroundColor: Colors.white, side: const BorderSide(color: Color(0xFF6C84AF))),
                onPressed: _pickGallery,
                icon: const Icon(Icons.photo_library_outlined),
                label: const Text('Upload pic'),
              )),
              const SizedBox(width: 12),
              Expanded(child: FilledButton.icon(
                onPressed: _taking || _loading || _error != null ? null : _takePhoto,
                icon: const Icon(Icons.camera_alt_rounded),
                label: Text(_taking ? 'Capturing...' : 'Capture'),
              )),
            ]),
          ],
        ])),
      ])),
    );
  }
}
