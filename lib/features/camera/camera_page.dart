import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../models/fixly_report.dart';

class CapturedImage {
  const CapturedImage(this.file, this.source);
  final File file;
  final CaptureSource source;
}

/// Real native camera preview and picture capture.
/// No AI inference is represented as implemented here.
class CameraPage extends StatefulWidget {
  const CameraPage({super.key, required this.onCaptured});
  final ValueChanged<CapturedImage> onCaptured;

  @override
  State<CameraPage> createState() => _CameraPageState();
}

class _CameraPageState extends State<CameraPage> with WidgetsBindingObserver {
  CameraController? _controller;
  bool _loading = true;
  bool _taking = false;
  String? _error;

  @override
  void initState() {
    super.initState();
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
    } catch (e) {
      if (!mounted) return;
      setState(() { _error = 'Camera unavailable: $e'; _loading = false; });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive || state == AppLifecycleState.paused) {
      final c = _controller;
      _controller = null;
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
      widget.onCaptured(CapturedImage(File(photo.path), CaptureSource.camera));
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
        title: const Text('Live camera')),
      body: SafeArea(child: Column(children: [
        const Padding(padding: EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: Text('Point your camera toward a civic issue.',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700))),
        Expanded(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 16),
          child: ClipRRect(borderRadius: BorderRadius.circular(22),
            child: Container(color: const Color(0xFF172F57), width: double.infinity,
              child: _loading ? const Center(child:CircularProgressIndicator(color:Colors.white))
                : _error != null ? Column(mainAxisAlignment: MainAxisAlignment.center,children:[
                    const Icon(Icons.no_photography_outlined,color:Colors.white,size:46),
                    const SizedBox(height:12),
                    Padding(padding:const EdgeInsets.all(18),child:Text(_error!,textAlign:TextAlign.center,style:const TextStyle(color:Colors.white))),
                    FilledButton(onPressed: _startCamera, child: const Text('Try again')),
                    TextButton(onPressed: openAppSettings, child:const Text('Open settings',style:TextStyle(color:Colors.white))),
                  ])
                : camera != null && camera.value.isInitialized
                  ? Center(child:AspectRatio(aspectRatio:camera.value.aspectRatio,child:CameraPreview(camera)))
                  : const Center(child:Text('Camera unavailable',style:TextStyle(color:Colors.white))),
          )),
        )),
        Container(padding:const EdgeInsets.fromLTRB(20,18,20,22),child:Column(children:[
          const Row(mainAxisAlignment:MainAxisAlignment.center,children:[
            Icon(Icons.info_outline,color:Color(0xFFC3D4F5),size:17),SizedBox(width:7),
            Flexible(child:Text('AI identification is not connected in this milestone.',
              style:TextStyle(color:Color(0xFFC3D4F5),fontSize:12))),
          ]),
          const SizedBox(height:20),
          Row(children:[
            Expanded(child:OutlinedButton.icon(
              style:OutlinedButton.styleFrom(foregroundColor:Colors.white,side:const BorderSide(color:Color(0xFF6C84AF))),
              onPressed:_pickGallery,icon:const Icon(Icons.photo_library_outlined),label:const Text('Upload pic'))),
            const SizedBox(width:12),
            Expanded(child:FilledButton.icon(onPressed:_taking || _loading || _error != null ? null:_takePhoto,
              icon:const Icon(Icons.camera_alt_rounded),label:Text(_taking?'Capturing...':'Capture'))),
          ]),
        ])),
      ])),
    );
  }
}
