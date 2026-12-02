import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../../core/palette.dart';
import '../../models/fixly_user.dart';
import '../../services/local_store.dart';
import 'camera_page.dart';

class ReportReviewPage extends StatefulWidget {
  const ReportReviewPage({super.key, required this.capture, required this.user});
  final CapturedImage capture;
  final FixlyUser user;

  @override
  State<ReportReviewPage> createState() => _ReportReviewPageState();
}

class _ReportReviewPageState extends State<ReportReviewPage> {
  final _description = TextEditingController();
  bool _busy = false;
  String? _locationNotice;

  @override
  void dispose() { _description.dispose(); super.dispose(); }

  Future<void> _save() async {
    setState(() => _busy = true);
    Position? pos;
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (enabled) {
        var permission = await Geolocator.checkPermission();
        if (permission == LocationPermission.denied) permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.always || permission == LocationPermission.whileInUse) {
          pos = await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(accuracy: LocationAccuracy.high,
              timeLimit: Duration(seconds: 8)),
          );
        } else { _locationNotice = 'Location permission denied; saved without GPS.'; }
      } else { _locationNotice = 'Location services disabled; saved without GPS.'; }
    } catch (_) { _locationNotice = 'GPS could not be obtained; saved without location.'; }

    try {
      final report = await LocalStore.instance.addReport(
        user: widget.user, imagePath: widget.capture.file.path,
        source: widget.capture.source,
        description: _description.text.trim(),
        category: widget.capture.category,
        latitude: pos?.latitude, longitude: pos?.longitude,
        gpsAccuracyM: pos?.accuracy,
        gpsCapturedAt: pos?.timestamp,
      );
      if (!mounted) return;
      Navigator.pop(context, report);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(
        'Evidence saved locally (${report.id.substring(0,8)}). ${_locationNotice ?? ''}')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not save evidence: $e')));
    } finally { if (mounted) setState(() => _busy = false); }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Review capture')),
    body: SafeArea(child: ListView(padding: const EdgeInsets.all(20), children: [
      ClipRRect(borderRadius: BorderRadius.circular(20),child:Image.file(widget.capture.file,
        height:280,width:double.infinity,fit:BoxFit.cover,
        errorBuilder: (_, __, ___) => Container(
          height: 280, color: const Color(0xFF102E65),
          child: const Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(Icons.videocam_rounded, color: Colors.white, size: 48),
            SizedBox(height: 10),
            Text('Recorded Video Evidence', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
            SizedBox(height: 4),
            Text('Dashcam real-time video capture', style: TextStyle(color: Color(0xFFC3D4F5), fontSize: 12)),
          ]),
        ),
      )),
      const SizedBox(height:22),
      const Text('Evidence captured',style:TextStyle(fontSize:24,fontWeight:FontWeight.w800,color:FixlyColors.ink)),
      const SizedBox(height:8),
      Text(widget.capture.category != null
        ? 'Real-time AI object detection tagged this issue on the camera feed.'
        : 'Photo captured cleanly.',
        style:const TextStyle(color:FixlyColors.muted)),
      const SizedBox(height:18),
      Container(padding:const EdgeInsets.all(14),
        decoration:BoxDecoration(color:widget.capture.category != null ? const Color(0xFFE6F4EA) : const Color(0xFFEDF3FF),borderRadius:BorderRadius.circular(15)),
        child:Row(children:[
          Icon(widget.capture.category != null ? Icons.check_circle_outline_rounded : Icons.pending_outlined,
            color: widget.capture.category != null ? FixlyColors.teal : FixlyColors.blue),
          const SizedBox(width:10),
          Expanded(child:Text('Category: ${widget.capture.category ?? "Awaiting AI model classification"}',
            style:TextStyle(fontWeight:FontWeight.w700, color: widget.capture.category != null ? FixlyColors.teal : FixlyColors.ink)))])),
      const SizedBox(height:18),
      TextField(controller:_description,maxLines:3,
        decoration:const InputDecoration(labelText:'Describe the issue (optional)',
          hintText:'Leave blank if the photo tells the story.')),
      const SizedBox(height:15),
      const Text('Location permission will be requested only when saving this capture. The location may be approximate.',
        style:TextStyle(fontSize:12,color:FixlyColors.muted)),
      const SizedBox(height:20),
      FilledButton.icon(onPressed:_busy?null:_save,
        icon:const Icon(Icons.save_alt_rounded),
        label:Text(_busy?'Saving...':'Save evidence on device')),
      const SizedBox(height:10),
      OutlinedButton(onPressed:_busy?null:()=>Navigator.pop(context),child:const Text('Retake / cancel')),
    ])),
  );
}
