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

  void _openAccountSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40, height: 4,
                decoration: BoxDecoration(color: FixlyColors.line, borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 20),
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
                      Text(widget.user.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 2),
                      Text(widget.user.email, style: const TextStyle(color: FixlyColors.muted, fontSize: 13)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            const Chip(
              avatar: Icon(Icons.person_outline, size: 18, color: FixlyColors.blue),
              label: Text('Citizen account', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
              backgroundColor: Color(0xFFEDF3FF),
            ),
            const SizedBox(height: 16),
            const Text(
              'Local development mode: accounts stay on this device. No Firebase sync is connected yet.',
              style: TextStyle(color: FixlyColors.muted, fontSize: 12, height: 1.4),
            ),
            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.redAccent,
                  side: const BorderSide(color: Colors.redAccent),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: () async {
                  Navigator.pop(ctx);
                  await widget.onLogout();
                },
                icon: const Icon(Icons.logout),
                label: const Text('Sign out', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(child: IndexedStack(index:_tab,children:[
      _home(),
      ReportsPage(key:ValueKey(_refresh), user:widget.user),
    ])),
    bottomNavigationBar: NavigationBar(selectedIndex:_tab,
      onDestinationSelected:(i)=>setState(() => _tab=i),
      destinations:const [
        NavigationDestination(icon:Icon(Icons.home_outlined),selectedIcon:Icon(Icons.home_rounded),label:'Home'),
        NavigationDestination(icon:Icon(Icons.assignment_outlined),selectedIcon:Icon(Icons.assignment_rounded),label:'Reports'),
      ]),
  );

  Widget _home() => ListView(padding:const EdgeInsets.fromLTRB(20,23,20,28),children:[
    Row(mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[
      const FixlyBrand(),
      InkWell(
        onTap: _openAccountSheet,
        borderRadius: BorderRadius.circular(24),
        child: Tooltip(
          message: 'Account profile',
          child: CircleAvatar(
            backgroundColor: const Color(0xFFE8F0FF),
            child: Text(
              widget.user.name.isEmpty ? 'C' : widget.user.name[0].toUpperCase(),
              style: const TextStyle(color: FixlyColors.blue, fontWeight: FontWeight.w800),
            ),
          ),
        ),
      ),
    ]),
    const SizedBox(height:25),
    Container(padding:const EdgeInsets.all(23),
      decoration:BoxDecoration(
        gradient:const LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,
          colors:[Color(0xFF123C94),Color(0xFF285FE8)]),
        borderRadius:BorderRadius.circular(25)),
      child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text('HELLO, ${widget.user.name.split(' ').first.toUpperCase()}',
          style:const TextStyle(color:Color(0xFFD2E0FF),fontSize:11,letterSpacing:1.4,fontWeight:FontWeight.w800)),
        const SizedBox(height:10),
        const Text('Make your city better',
          style:TextStyle(fontSize:29,fontWeight:FontWeight.w900,color:Colors.white,height:1.1,letterSpacing:-.7)),
        const SizedBox(height:12),
        const Text('Use your camera or an existing picture to capture a civic issue.',
          style:TextStyle(color:Color(0xFFD9E6FF),height:1.5)),
      ])),
    const SizedBox(height:25),
    const Text('Report an issue',style:TextStyle(fontWeight:FontWeight.w800,fontSize:20,color:FixlyColors.ink)),
    const SizedBox(height:7),
    const Text('Two simple ways to capture evidence.',style:TextStyle(color:FixlyColors.muted)),
    const SizedBox(height:14),
    Row(children:[
      Expanded(child:InfoCard(icon:Icons.camera_alt_outlined,title:'Live camera',
        subtitle:'Open a live camera preview.',onTap:_capture)),
      const SizedBox(width:12),
      Expanded(child:InfoCard(icon:Icons.photo_library_outlined,title:'Upload picture',
        subtitle:'Choose a photo from gallery.',onTap:_upload)),
    ]),
    const SizedBox(height:18),
    Card(child:Padding(padding:const EdgeInsets.all(18),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Row(children:[
        const Icon(Icons.directions_car_filled_outlined,color:FixlyColors.blue),
        const SizedBox(width:10),
        const Expanded(child:Text('Autonomous dashcam',style:TextStyle(fontWeight:FontWeight.w800,fontSize:16))),
        Container(padding:const EdgeInsets.symmetric(horizontal:9,vertical:5),
          decoration:BoxDecoration(color:const Color(0xFFEDF3FF),borderRadius:BorderRadius.circular(20)),
          child:const Text('Video mode ready',style:TextStyle(color:FixlyColors.blue,fontSize:10,fontWeight:FontWeight.w700))),
      ]),
      const SizedBox(height:10),
      const Text('Open camera preview in continuous live video recording mode. Automatic real-time civic issue detection will trigger reports in a future update.',
        style:TextStyle(color:FixlyColors.muted,fontSize:13,height:1.5)),
      const SizedBox(height:13),
      SizedBox(width:double.infinity,child:FilledButton.icon(onPressed:_captureDashcam,
        icon:const Icon(Icons.videocam_outlined),label:const Text('Start video recording (Dashcam)'))),
    ]))),
    const SizedBox(height:16),
    if (_cameraPermission != null && !_cameraPermission!.isGranted)
      Card(child:Padding(padding:const EdgeInsets.all(14),child:Row(children:[
        const Icon(Icons.camera_alt_outlined,color:FixlyColors.amber),
        const SizedBox(width:12),
        const Expanded(child:Text('Camera permission is off. You can use Upload picture or enable access in Android settings.',
          style:TextStyle(fontSize:12,color:FixlyColors.ink))),
        TextButton(onPressed:openAppSettings,child:const Text('Settings')),
      ]))),
    const SizedBox(height:16),
    const Text('Your previous captures are kept in the Reports tab.',
      style:TextStyle(color:FixlyColors.muted,fontSize:12.5)),
  ]);
}
