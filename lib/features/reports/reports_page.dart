import 'dart:io';
import 'package:flutter/material.dart';
import '../../core/palette.dart';
import '../../models/fixly_report.dart';
import '../../models/fixly_user.dart';
import '../../services/local_store.dart';

class ReportsPage extends StatelessWidget {
  const ReportsPage({super.key,required this.user});
  final FixlyUser user;

  @override
  Widget build(BuildContext context) {
    final reports = LocalStore.instance.reports.where((r)=>r.citizenId==user.id).toList();
    return ListView(padding:const EdgeInsets.all(20),children:[
      const Text('My reports',style:TextStyle(fontSize:27,fontWeight:FontWeight.w800,color:FixlyColors.ink)),
      const SizedBox(height:7),
      const Text('Evidence you captured is shown here, not on the home screen.',
        style:TextStyle(color:FixlyColors.muted)),
      const SizedBox(height:18),
      if (reports.isEmpty)
        const Card(child:Padding(padding:EdgeInsets.all(32),child:Column(children:[
          Icon(Icons.assignment_outlined,size:46,color:FixlyColors.blue),SizedBox(height:12),
          Text('No reports yet',style:TextStyle(fontSize:18,fontWeight:FontWeight.w700)),
          SizedBox(height:8),Text('Open Home, take a photo or upload a picture.',textAlign:TextAlign.center),
        ])))
      else for (final report in reports) Padding(padding:const EdgeInsets.only(bottom:12),child:Card(
        child:InkWell(borderRadius:BorderRadius.circular(20),onTap:()=>Navigator.push(context,
          MaterialPageRoute(builder:(_)=>ReportDetailPage(report:report))),
          child:Padding(padding:const EdgeInsets.all(14),child:Row(children:[
            ClipRRect(borderRadius:BorderRadius.circular(12),child:Image.file(File(report.evidencePath),
              width:75,height:75,fit:BoxFit.cover,errorBuilder:(_,__,___)=>const SizedBox(width:75,height:75,child:Icon(Icons.broken_image_outlined)))),
            const SizedBox(width:12),
            Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              Text(report.category??'Unclassified capture',style:const TextStyle(fontWeight:FontWeight.w800)),
              const SizedBox(height:5),
              Text(report.source.name.toUpperCase(),style:const TextStyle(color:FixlyColors.muted,fontSize:11)),
              const SizedBox(height:7),
              Text(report.status.label,style:const TextStyle(color:FixlyColors.blue,fontSize:12,fontWeight:FontWeight.w700)),
            ])),
            const Icon(Icons.chevron_right_rounded,color:FixlyColors.muted),
          ]))),
        )),
      const SizedBox(height:10),
      const Text('Local development mode: saved captures are not submitted to Firebase and are not yet categorized by AI.',
        style:TextStyle(color:FixlyColors.muted,fontSize:12)),
    ]);
  }
}

class ReportDetailPage extends StatelessWidget {
  const ReportDetailPage({super.key,required this.report});
  final FixlyReport report;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar:AppBar(title:const Text('Report details')),
    body:ListView(padding:const EdgeInsets.all(20),children:[
      ClipRRect(borderRadius:BorderRadius.circular(18),
        child:Image.file(File(report.evidencePath),height:260,fit:BoxFit.cover)),
      const SizedBox(height:18),
      Text(report.category??'Awaiting AI classification',style:const TextStyle(fontSize:24,fontWeight:FontWeight.w800)),
      const SizedBox(height:7),
      Text('Status: ${report.status.label}',style:const TextStyle(color:FixlyColors.blue,fontWeight:FontWeight.w700)),
      const SizedBox(height:12),
      Text('Source: ${report.source.name}'),
      Text('Captured: ${report.createdAt.toLocal()}'),
      const SizedBox(height:8),
      if (report.latitude!=null) Text('Approximate location: ${report.latitude!.toStringAsFixed(6)}, ${report.longitude!.toStringAsFixed(6)}')
      else const Text('GPS: unavailable'),
      if (report.description.isNotEmpty) ...[
        const SizedBox(height:14),
        Text(report.description),
      ],
      const SizedBox(height:18),
      const Card(child:Padding(padding:EdgeInsets.all(16),
        child:Text('This is a local evidence record. AI inference, automatic routing and Firebase sync are planned integration steps.'))),
    ]),
  );
}
