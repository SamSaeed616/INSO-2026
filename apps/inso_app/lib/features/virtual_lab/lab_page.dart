import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/l10n/locale.dart';
import '../student_shared/shell/command_palette.dart';
import '../student_shared/student_api.dart';
import '../student_shared/student_widgets.dart';
import 'lab_attenuation.dart';
import 'lab_half_life.dart';
import 'lab_intro.dart';
import 'lab_inverse_square.dart';
import 'lab_tools.dart';
import 'lab_uncertainty.dart';
import 'lab_units.dart';

const _keys=['attenuation','inverse-square','half-life','uncertainty','units'];
final _sessions=FutureProvider.autoDispose.family<List<Json>,String>((ref,key)=>ref.watch(studentApiProvider).labSessions(key));

class LabPage extends ConsumerStatefulWidget {
  const LabPage({super.key,required this.initialTab});
  final int initialTab;
  @override
  ConsumerState<LabPage> createState()=>_LabPageState();
}
class _LabPageState extends ConsumerState<LabPage>{
  final labs=List.generate(5,(_)=>LabData());
  int revision=0;
  @override
  void dispose(){for(final lab in labs){lab.dispose();}super.dispose();}
  @override
  Widget build(BuildContext context){
    final tab=widget.initialTab.clamp(0,4);
    final data=labs[tab];
    return ListenableBuilder(listenable:data,builder:(context,_)=>StudentPage(
      route:'/app/lab',title:labName(context,tab),entityType:'lab',entityId:_keys[tab],
      visibleState:{'activeLab':_keys[tab],for(final entry in data.snapshot.entries) if(entry.value is num||entry.value is bool) entry.key:entry.value as Object},
      children:[
        Wrap(spacing:8,runSpacing:6,children:[for(var i=0;i<5;i++)ChoiceChip(avatar:LabGlyph(index:i,size:20),label:Text(labName(context,i)),selected:i==tab,onSelected:(_)=>context.go('/app/lab?tab=$i'))]),
        Align(alignment:AlignmentDirectional.centerEnd,child:TextButton.icon(onPressed:()=>_open(tab),icon:const Icon(Icons.folder_open),label:Text(tr(context,'Saved sessions','الجلسات المحفوظة')))),
        LabIntro(tab:tab),
        const SizedBox(height:16),
        KeyedSubtree(key:ValueKey((tab,revision)),child:switch(tab){0=>AttenuationLab(data),1=>InverseSquareLab(data),2=>HalfLifeLab(data),3=>UncertaintyLab(data),_=>UnitsLab(data)}),
      ],
    ));
  }
  Future<void> _open(int tab) async {
    final snapshot=await showModalBottomSheet<Json>(context:context,isScrollControlled:true,builder:(context)=>_SessionDrawer(labKey:_keys[tab],name:labName(context,tab),snapshot:labs[tab].snapshot));
    if(mounted&&snapshot!=null){setState(()=>revision++);labs[tab].load(snapshot);}
  }
}

class _SessionDrawer extends ConsumerStatefulWidget {
  const _SessionDrawer({required this.labKey,required this.name,required this.snapshot});
  final String labKey,name;
  final Json snapshot;
  @override
  ConsumerState<_SessionDrawer> createState()=>_SessionDrawerState();
}
class _SessionDrawerState extends ConsumerState<_SessionDrawer>{
  bool busy=false;
  Object? failure;
  String title='';
  Future<void> perform(Future<void> Function(StudentApi) action) async {
    setState((){busy=true;failure=null;});
    try{await action(ref.read(studentApiProvider));if(mounted)ref.invalidate(_sessions(widget.labKey));}
    catch(e){if(mounted)setState(()=>failure=e);}
    finally{if(mounted)setState(()=>busy=false);}
  }
  Future<void> remove(String id) async {
    final yes=await showDialog<bool>(context:context,builder:(context)=>AlertDialog(title:Text(tr(context,'Delete this saved session?','حذف هذه الجلسة المحفوظة؟')),actions:[TextButton(onPressed:()=>Navigator.pop(context,false),child:Text(tr(context,'Cancel','إلغاء'))),FilledButton(onPressed:()=>Navigator.pop(context,true),child:Text(tr(context,'Delete','حذف')))]));
    if(mounted&&yes==true)await perform((api)=>api.deleteLab(id));
  }
  @override
  Widget build(BuildContext context)=>SafeArea(child:SizedBox(height:MediaQuery.sizeOf(context).height*.72,child:ListView(padding:EdgeInsetsDirectional.fromSTEB(20,12,20,20+MediaQuery.viewInsetsOf(context).bottom),children:[
    SectionHeader(tr(context,'Saved sessions','الجلسات المحفوظة'),subtitle:widget.name),
    TextField(maxLength:200,onChanged:(v)=>title=v,decoration:InputDecoration(labelText:tr(context,'Session title','عنوان الجلسة'))),
    FilledButton.icon(onPressed:busy?null:()=>perform((api)async{await api.saveLab(widget.labKey,title.trim().isEmpty?widget.name:title.trim(),widget.snapshot);}),icon:const Icon(Icons.save_outlined),label:Text(tr(context,'Save current parameters','احفظ المعلمات الحالية'))),
    if(failure!=null) Text(studentError(context,failure!)),
    AsyncStateView(value:ref.watch(_sessions(widget.labKey)),retry:()=>ref.invalidate(_sessions(widget.labKey)),data:(items)=>items.isEmpty?EmptyScienceState(title:tr(context,'No saved sessions','لا توجد جلسات محفوظة')):Column(children:[for(final item in items)ListTile(title:Text(text(item,'title')),subtitle:Text(text(item,'updatedAt').split('T').first,style:tabular),onTap:busy?null:()=>Navigator.pop(context,object(item['payload'])),trailing:IconButton(onPressed:busy?null:()=>remove(text(item,'id')),tooltip:tr(context,'Delete session','حذف الجلسة'),icon:const Icon(Icons.delete_outline)))])),
  ])));
}
