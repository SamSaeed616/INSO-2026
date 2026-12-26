import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/database/app_db.dart';
import '../../core/l10n/locale.dart';
import '../../core/widgets/smart_math_text.dart';
import '../auth/auth_controller.dart';
import '../student_shared/student_api.dart';
import '../student_shared/student_content.dart';
import '../student_shared/student_widgets.dart';

final _blueprints=FutureProvider.autoDispose<List<Json>>((ref)=>ref.watch(studentApiProvider).blueprints());
class ExamPage extends ConsumerStatefulWidget {
  const ExamPage({super.key});
  @override
  ConsumerState<ExamPage> createState()=>_ExamPageState();
}
class _ExamPageState extends ConsumerState<ExamPage>{
  Json? session,draft;
  final edits=<String,Json>{};
  late final Timer timer;
  final _tick=ValueNotifier<int>(0);
  bool _expiryShown=false;
  bool linear=false,busy=false,checking=true;
  String? saveStatus;
  int index=0;
  String get account=>ref.read(authProvider).asData?.value?.user.id??'';
  static const draftKey='active-exam';
  bool get active=>session?['status']=='active';
  int get remaining=>secondsUntil(text(session??{},'endsAt'));
  int secondsUntil(String iso)=>DateTime.tryParse(iso)?.difference(DateTime.now()).inSeconds.clamp(0,1<<30)??0;
  @override
  void initState(){
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_)=>_loadDraft());
    timer=Timer.periodic(const Duration(seconds:1),(t){if(!mounted||!active)return;_tick.value++;if(remaining==0&&!_expiryShown){_expiryShown=true;setState((){});}if(t.tick%10==0&&!busy&&edits.isNotEmpty)_save();});
  }
  @override
  void dispose(){timer.cancel();_tick.dispose();super.dispose();}
  Future<void> _loadDraft() async {
    if(!mounted)return;
    try{final data=await ref.read(appDbProvider).get(account:account,collection:OfflineCollection.drafts,key:draftKey);if(mounted&&data?['id'] is String)setState(()=>draft=object(data));}
    catch(_){if(mounted)setState(()=>saveStatus=tr(context,'Local recovery unavailable','الاستعادة المحلية غير متاحة'));}
    finally{if(mounted)setState(()=>checking=false);}
  }
  Future<bool> _cache(String owner,AppDb db,Json value) async {
    try{await db.put(account:owner,collection:OfflineCollection.drafts,key:draftKey,payload:value);return true;}
    catch(_){return false;}
  }
  Future<void> _start(Json blueprint) async {
    setState(()=>busy=true);
    final db=ref.read(appDbProvider), owner=account;
    await studentAction(context,()async{
      final created=await ref.read(studentApiProvider).startExam({'blueprintId':blueprint['id'],'navigation':linear?'linear':'free'});
      final cached=await _cache(owner,db,{'id':created['id']});
      if(!mounted)return;
      setState((){session=created;draft=null;index=0;_expiryShown=false;saveStatus=cached?null:tr(context,'Local recovery unavailable','الاستعادة المحلية غير متاحة');});
    });
    if(mounted)setState(()=>busy=false);
  }
  Future<void> _resume() async {
    setState(()=>busy=true);
    await studentAction(context,()async{
      final fetched=await ref.read(studentApiProvider).exam(text(draft!,'id'));
      if(!mounted)return;
      final saved=object(draft!['edits']);
      final shown=rows(fetched['problems']).map((p)=>p['id']).toSet();
      setState((){session=fetched;_expiryShown=false;index=fetched['navigation']=='linear'?number(fetched['currentIndex']).toInt():0;if(active)for(final e in saved.entries){if(shown.contains(e.key))edits[e.key]=object(e.value);}draft=null;});
    });
    if(mounted)setState(()=>busy=false);
  }
  Future<void> _save({bool advance=false,bool submit=false}) async {
    if(busy||!active)return;
    final expired=remaining==0;
    final valid=edits.values.every((parts)=>parts.values.every((part)=>validNumeric(text(object(part),'value'))));
    if(!valid&&!expired&&(advance||submit)){notice(context,tr(context,'Correct invalid numbers before continuing.','صحح الأعداد قبل المتابعة.'));return;}
    final id=text(session!,'id'),owner=account;
    final db=ref.read(appDbProvider),api=ref.read(studentApiProvider);
    final payload=<String,Json>{for(final entry in edits.entries)entry.key:{for(final p in entry.value.entries)p.key:{...object(p.value),if(text(object(p.value),'value').isEmpty)'value':null}}};
    setState(()=>busy=true);
    final local=await _cache(owner,db,{'id':id,'edits':payload});
    if(!mounted)return;
    try{
      Json updated=session!;
      if(!expired&&valid&&(payload.isNotEmpty||advance))updated=await api.saveExam(id,{if(payload.isNotEmpty)'answers':payload,if(advance)'advance':true});
      if(submit)updated=await api.submitExam(id,{});
      final synced=valid||expired;
      if(synced)await _cache(owner,db,{'id':id});
      if(mounted)setState((){session=updated;if(synced)edits.clear();if(updated['navigation']=='linear')index=number(updated['currentIndex']).toInt();saveStatus=!synced?(local?tr(context,'Invalid input · local draft only','إدخال غير صالح · مسودة محلية فقط'):tr(context,'Invalid input · not saved','إدخال غير صالح · لم يُحفظ')):expired?tr(context,'Time expired','انتهى الوقت'):tr(context,'Synced to server','تمت المزامنة');});
      if(submit&&mounted)ref.invalidate(summaryProvider);
    }catch(e){if(mounted)setState(()=>saveStatus=local?tr(context,'Local draft · server sync failed','مسودة محلية · تعذّرت المزامنة'):studentError(context,e));}
    finally{if(mounted)setState(()=>busy=false);}
  }
  @override
  Widget build(BuildContext context)=>StudentPage(route:'/app/exam',title:tr(context,'Exam mode','وضع الاختبار'),entityType:'exam',children:[
    if(session==null) _builder() else if(active) _workbench() else _report(),
  ]);
  Widget _builder()=>Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    if(checking)const LinearProgressIndicator(),
    if(saveStatus!=null)Text(saveStatus!),
    if(draft!=null)ForgeCard(child:ListTile(leading:const Icon(Icons.restore),title:Text(tr(context,'Recover your last exam','استعد اختبارك الأخير')),trailing:FilledButton(onPressed:busy?null:_resume,child:Text(tr(context,'Resume','استئناف'))))),
    SwitchListTile(value:linear,onChanged:busy?null:(v)=>setState(()=>linear=v),title:Text(tr(context,'Strict Linear Lock','تنقّل خطّي صارم')),subtitle:Text(tr(context,'On: forward only. Off: free navigation.','مفعّل: للأمام فقط. غير مفعّل: تنقّل حر.'))),
    SectionHeader(tr(context,'Published blueprints','مخططات الاختبار المنشورة'),subtitle:tr(context,'Custom exam creation is not offered by the server.','لا يدعم الخادم إنشاء اختبار مخصص.')),
    AsyncStateView(value:ref.watch(_blueprints),retry:()=>ref.invalidate(_blueprints),data:(items)=>items.isEmpty?EmptyScienceState(title:tr(context,'No published exam blueprints','لا توجد مخططات اختبارات منشورة')):Column(children:[for(final b in items)ListTile(title:Text(localized(context,b,'title')),subtitle:Text(tr(context,'${b['durationMinutes']} min','${b['durationMinutes']} دقيقة'),style:tabular),trailing:FilledButton(onPressed:busy||checking||draft!=null?null:()=>_start(b),child:Text(tr(context,'Start','ابدأ'))))])),
  ]);
  Widget _workbench(){
    final s=session!, locked=s['navigation']=='linear';
    final problems=rows(s['problems']);
    final total=rows(s['sections']).fold<int>(0,(n,row)=>n+(row['problemIds'] is List?(row['problemIds'] as List).length:0));
    final problem=problems.isEmpty?null:locked?problems.first:problems[index.clamp(0,problems.length-1)];
    final duration=(DateTime.tryParse(text(s,'endsAt'))?.difference(DateTime.tryParse(text(s,'startedAt'))??DateTime.now()).inSeconds??1).clamp(1,1<<30);
    return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      ValueListenableBuilder<int>(valueListenable:_tick,builder:(context,_,_){
        final left=remaining;
        final fraction=(left/duration).clamp(0.0,1.0);
        final color=fraction<=.05?Theme.of(context).colorScheme.error:fraction<=.20?(Theme.of(context).brightness==Brightness.dark?const Color(0xffffbf62):const Color(0xff8b4f00)):Theme.of(context).colorScheme.onSurface;
        final clock=[left~/3600,left~/60%60,left%60].map((n)=>n.toString().padLeft(2,'0')).join(':');
        return ForgeCard(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          Wrap(spacing:10,runSpacing:6,crossAxisAlignment:WrapCrossAlignment.center,children:[
            Icon(fraction<=.2?Icons.warning_amber:Icons.timer_outlined,color:color),Text(clock,style:tabular.copyWith(fontSize:26,color:color)),
            MetricPill(locked?tr(context,'Forward only','للأمام فقط'):tr(context,'Free navigation','تنقّل حر'),'${index+1} / $total',icon:locked?Icons.lock_outline:Icons.open_with),
            Chip(label:Text(busy?tr(context,'Saving…','جارٍ الحفظ…'):saveStatus??tr(context,'Autosave every 10 s','حفظ تلقائي كل ١٠ ثوانٍ'),style:tabular)),
          ]),
          const SizedBox(height:12),
          ClipRRect(borderRadius:BorderRadius.circular(99),child:LinearProgressIndicator(value:fraction,minHeight:7,color:color)),
        ]));
      }),
      if(!locked)Wrap(spacing:5,children:[for(var i=0;i<problems.length;i++)ChoiceChip(label:Text('${i+1}',style:tabular),selected:index==i,onSelected:busy?null:(_)=>setState(()=>index=i))]),
      if(problem!=null)KeyedSubtree(key:ValueKey(problem['id']),child:ForgeCard(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[SectionHeader(localized(context,problem,'title')),for(final part in rows(problem['parts']))_part(problem,part)]))),
      Wrap(spacing:8,children:[
        if(locked&&index+1<total)OutlinedButton(onPressed:busy||remaining==0?null:()async{if(await confirmStudent(context,tr(context,'Advance and lock this problem?','الانتقال وقفل هذه المسألة؟'))&&mounted)await _save(advance:true);},child:Text(tr(context,'Save & advance','احفظ وانتقل'))),
        FilledButton(onPressed:busy?null:_checklist,child:Text(tr(context,'Review and submit','راجع وسلّم'))),
      ]),
    ]);
  }
  Widget _part(Json problem,Json part){
    final pid=text(problem,'id'),key=text(part,'key');
    final saved=object(object(object(session!['answers'])[pid])[key]);
    final initial=object(edits[pid]?[key]??saved);
    void change(String field,String value){final parts=edits[pid]??={};final response=object(parts[key]??saved);parts[key]={...response,field:value};}
    return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      MetricPill('($key)','${part['maxPoints']}'),SmartMathText(contentText(context,part['prompt'])),
      Wrap(spacing:10,children:[for(final (field,label) in [('value',tr(context,'Numeric answer','الإجابة العددية')),('unit',tr(context,'Unit','الوحدة'))])SizedBox(width:150,child:TextFormField(enabled:!busy&&remaining>0,initialValue:text(initial,field),maxLength:64,style:tabular,onChanged:(v)=>change(field,field=='value'?numericText(v):v),decoration:InputDecoration(labelText:label,counterText:'')))]),
      TextFormField(enabled:!busy&&remaining>0,initialValue:text(initial,'text'),maxLength:4000,maxLines:2,onChanged:(v)=>change('text',v),decoration:InputDecoration(labelText:tr(context,'Working','خطوات الحل'),counterText:'')),
    ]);
  }
  Future<void> _checklist() async {
    final answered={...object(session?['answers']),...edits}.values.where((v)=>object(v).values.any((part)=>object(part).values.any((field)=>field is String&&field.trim().isNotEmpty))).length;
    if(await confirmStudent(context,tr(context,'Pre-submit checklist','قائمة التحقق قبل التسليم'),content:remaining==0?tr(context,'Time expired. Only answers already saved to the server will be graded.','انتهى الوقت. ستُصحح الإجابات المحفوظة على الخادم فقط.'):tr(context,'$answered problems have responses. Check values, units and working. Submission is final.','$answered مسألة لها إجابات. تحقق من القيم والوحدات والخطوات. التسليم نهائي.'),action:tr(context,'Submit exam','سلّم الاختبار'))&&mounted)await _save(submit:true);
  }
  Widget _report(){
    final report=object(session?['report']);
    return ForgeCard(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      SectionHeader(tr(context,'Diagnostic report','التقرير التشخيصي')),
      MetricPill(tr(context,'Awarded points','النقاط المحرزة'),'${report['awarded']??'—'} / ${report['maxScore']??'—'}'),
      for(final problem in rows(report['problems'])) ...[
        Text(localized(context,rows(session!['problems']).where((p)=>p['id']==problem['problemId']).firstOrNull??{},'title')),
        Wrap(spacing:8,children:[for(final part in rows(problem['parts']))MetricPill('(${part['key']})','${part['awarded']??'—'} / ${part['maxPoints']??'—'}')]),
      ],
      TextButton(onPressed:(){setState((){session=null;saveStatus=null;});},child:Text(tr(context,'Back to blueprints','العودة إلى المخططات'))),
    ]));
  }
}
