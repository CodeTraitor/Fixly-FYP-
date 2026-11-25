import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';

import '../../core/palette.dart';
import '../../models/fixly_report.dart';
import '../../models/fixly_user.dart';
import '../../services/local_store.dart';
import '../../widgets/fixly_brand.dart';

class EmployeeShell extends StatefulWidget {
  const EmployeeShell({super.key,required this.user,required this.onLogout});
  final FixlyUser user;
  final Future<void> Function() onLogout;

  @override
  State<EmployeeShell> createState() => _EmployeeShellState();
}

class _EmployeeShellState extends State<EmployeeShell> {
  int _tab=0;

  @override
  Widget build(BuildContext context)=>Scaffold(
    body:SafeArea(child:IndexedStack(index:_tab,children:[
      _tasks(showCompleted:false),
      _tasks(showCompleted:true),
      _account(),
    ])),
    bottomNavigationBar:NavigationBar(selectedIndex:_tab,
      onDestinationSelected:(i)=>setState(()=>_tab=i),
      destinations:const [
        NavigationDestination(icon:Icon(Icons.work_outline),label:'Tasks'),
        NavigationDestination(icon:Icon(Icons.task_alt_outlined),label:'Completed'),
        NavigationDestination(icon:Icon(Icons.person_outline),label:'Account'),
      ]),
  );

  Future<void> _open(FixlyReport report) async {
    await Navigator.push(context,MaterialPageRoute(builder:(_)=>EmployeeTaskPage(report:report)));
    if(mounted)setState((){});
  }

  Widget _tasks({required bool showCompleted}) {
    // DEVELOPMENT ONLY: All local citizen captures are visible here so both
    // interfaces can be evaluated on one phone. Production must use department-
    // scoped, server-authorized assignments instead.
    final reports=LocalStore.instance.reports.where((r)=>
      showCompleted ? r.status==ReportStatus.resolved : r.status!=ReportStatus.resolved).toList();
    return ListView(padding:const EdgeInsets.fromLTRB(20,22,20,28),children:[
      const FixlyBrand(),
      const SizedBox(height:26),
      Text(showCompleted?'Completed work':'Field worker dashboard',
        style:const TextStyle(fontSize:26,fontWeight:FontWeight.w800,color:FixlyColors.ink)),
      const SizedBox(height:8),
      Text(showCompleted?'Tasks with uploaded proof':'Welcome, ${widget.user.name}. Review assigned work and upload repair evidence.',
        style:const TextStyle(color:FixlyColors.muted)),
      const SizedBox(height:18),
      Card(child:Padding(padding:const EdgeInsets.all(18),child:Row(children:[
        Container(padding:const EdgeInsets.all(12),decoration:BoxDecoration(
          color:const Color(0xFFEEF3FF),borderRadius:BorderRadius.circular(14)),
          child:const Icon(Icons.assignment_outlined,color:FixlyColors.blue,size:30)),
        const SizedBox(width:15),
        Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text('${reports.length}',style:const TextStyle(fontSize:28,fontWeight:FontWeight.w800)),
          Text(showCompleted?'Completed':'Available demo cases',style:const TextStyle(color:FixlyColors.muted)),
        ]),
      ]))),
      const SizedBox(height:17),
      if(reports.isEmpty)const Card(child:Padding(padding:EdgeInsets.all(28),child:Center(child:Text('No tasks available yet.')))),
      for(final r in reports)Padding(padding:const EdgeInsets.only(bottom:11),child:Card(
        child:InkWell(onTap:()=>_open(r),borderRadius:BorderRadius.circular(20),
          child:Padding(padding:const EdgeInsets.all(14),child:Row(children:[
            ClipRRect(borderRadius:BorderRadius.circular(13),child:Image.file(File(r.evidencePath),
              width:70,height:70,fit:BoxFit.cover,
              errorBuilder:(_,__,___)=>const SizedBox(width:70,height:70,child:Icon(Icons.image_not_supported_outlined)))),
            const SizedBox(width:12),
            Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              Text(r.category??'Unclassified evidence',style:const TextStyle(fontWeight:FontWeight.w800)),
              const SizedBox(height:5),
              Text(r.status.label,style:const TextStyle(color:FixlyColors.blue,fontWeight:FontWeight.w700,fontSize:12)),
              const SizedBox(height:5),
              Text(r.id.substring(0,8).toUpperCase(),style:const TextStyle(color:FixlyColors.muted,fontSize:11)),
            ])),
            const Icon(Icons.chevron_right,color:FixlyColors.muted),
          ]))),
      )),
      const SizedBox(height:14),
      const Text('Demo only: this screen displays locally saved captures. Actual employee assignments and departmental permissions require Firebase integration.',
        style:TextStyle(fontSize:12,color:FixlyColors.muted)),
    ]);
  }

  Widget _account()=>ListView(padding:const EdgeInsets.all(22),children:[
    const Text('Employee account',style:TextStyle(fontSize:25,fontWeight:FontWeight.w800)),
    const SizedBox(height:20),
    Card(child:Padding(padding:const EdgeInsets.all(18),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text(widget.user.name,style:const TextStyle(fontSize:19,fontWeight:FontWeight.w800)),
      const SizedBox(height:6),Text(widget.user.email),
      const SizedBox(height:8),Text(widget.user.department??'No department',style:const TextStyle(color:FixlyColors.muted)),
    ]))),
    const SizedBox(height:20),
    OutlinedButton.icon(onPressed:widget.onLogout,icon:const Icon(Icons.logout),label:const Text('Sign out')),
  ]);
}

class EmployeeTaskPage extends StatefulWidget {
  const EmployeeTaskPage({super.key,required this.report});
  final FixlyReport report;
  @override State<EmployeeTaskPage> createState()=>_EmployeeTaskPageState();
}

class _EmployeeTaskPageState extends State<EmployeeTaskPage> {
  late FixlyReport report;
  File? _proof;
  final _note=TextEditingController();
  bool _saving=false;

  @override
  void initState(){super.initState();report=widget.report;}
  @override
  void dispose(){_note.dispose();super.dispose();}

  Future<void> _pickProof(ImageSource source)async{
    try{
      final image=await ImagePicker().pickImage(source:source,imageQuality:85,maxWidth:1800);
      if(!mounted||image==null)return;
      setState(()=>_proof=File(image.path));
    }catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Could not get proof image: $e')));}
  }

  Future<void> _update(ReportStatus status)async{
    if(status==ReportStatus.resolved&&_proof==null&&report.resolutionProofPath==null){
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Upload repair proof before resolving this task.')));
      return;
    }
    setState(()=>_saving=true);
    try{
      String? path=report.resolutionProofPath;
      if(_proof!=null){
        path=await LocalStore.instance.retainEvidence(_proof!.path,'proof_${const Uuid().v4()}');
      }
      report=report.copyWith(status:status,resolutionProofPath:path,resolutionNote:_note.text.trim());
      await LocalStore.instance.updateReport(report);
      if(!mounted)return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Task updated: ${status.label}')));
      Navigator.pop(context,true);
    }catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Could not update task: $e')));}
    finally{if(mounted)setState(()=>_saving=false);}
  }

  @override
  Widget build(BuildContext context)=>Scaffold(
    appBar:AppBar(title:const Text('Task details')),
    body:ListView(padding:const EdgeInsets.all(20),children:[
      ClipRRect(borderRadius:BorderRadius.circular(20),child:Image.file(File(report.evidencePath),
        height:240,fit:BoxFit.cover)),
      const SizedBox(height:20),
      Text(report.category??'Issue awaiting AI identification',
        style:const TextStyle(fontSize:23,fontWeight:FontWeight.w800)),
      const SizedBox(height:7),
      Text(report.status.label,style:const TextStyle(color:FixlyColors.blue,fontWeight:FontWeight.w700)),
      const SizedBox(height:10),
      if(report.latitude!=null)Text('Approximate GPS: ${report.latitude!.toStringAsFixed(5)}, ${report.longitude!.toStringAsFixed(5)}'),
      if(report.description.isNotEmpty)Padding(padding:const EdgeInsets.only(top:10),child:Text(report.description)),
      const SizedBox(height:20),
      const Divider(),
      const SizedBox(height:14),
      const Text('Repair progress',style:TextStyle(fontSize:19,fontWeight:FontWeight.w800)),
      const SizedBox(height:8),
      const Text('A photograph of the completed repair is mandatory before you can mark this task resolved.',
        style:TextStyle(color:FixlyColors.muted)),
      const SizedBox(height:14),
      TextField(controller:_note,maxLines:3,
        decoration:const InputDecoration(labelText:'Progress or repair note (optional)')),
      const SizedBox(height:14),
      Row(children:[
        Expanded(child:OutlinedButton.icon(onPressed:()=>_pickProof(ImageSource.camera),
          icon:const Icon(Icons.camera_alt_outlined),label:const Text('Take proof'))),
        const SizedBox(width:10),
        Expanded(child:OutlinedButton.icon(onPressed:()=>_pickProof(ImageSource.gallery),
          icon:const Icon(Icons.photo_library_outlined),label:const Text('Upload proof'))),
      ]),
      if(_proof!=null)...[
        const SizedBox(height:13),
        ClipRRect(borderRadius:BorderRadius.circular(14),child:Image.file(_proof!,height:170,fit:BoxFit.cover)),
      ],
      if(report.resolutionProofPath!=null && _proof==null)...[
        const SizedBox(height:13),
        const Text('Previously saved proof',style:TextStyle(fontWeight:FontWeight.w700)),
        Image.file(File(report.resolutionProofPath!),height:170,fit:BoxFit.cover),
      ],
      const SizedBox(height:20),
      OutlinedButton.icon(onPressed:_saving?null:()=>_update(ReportStatus.inProgress),
        icon:const Icon(Icons.build_outlined),label:const Text('Mark in progress')),
      const SizedBox(height:10),
      FilledButton.icon(onPressed:_saving?null:()=>_update(ReportStatus.resolved),
        icon:const Icon(Icons.task_alt),label:const Text('Resolve with proof')),
    ]),
  );
}
