import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/l10n/locale.dart';
import '../../core/learning/arabic_normalizer.dart';
import '../../core/learning/answer_grader.dart';
import '../../core/widgets/smart_math_text.dart';
import '../student_shared/student_api.dart';
import '../student_shared/student_content.dart';
import '../student_shared/student_widgets.dart';

final problemsProvider=FutureProvider.autoDispose.family<List<Json>,(String,int)>((ref,filter)=>ref.watch(studentApiProvider).problems({'limit':100,if(filter.$1.isNotEmpty)'track':filter.$1,if(filter.$2>0)'difficulty':filter.$2}));
final problemProvider=FutureProvider.autoDispose.family<Json,String>((ref,slug)=>ref.watch(studentApiProvider).problem(slug));
const errorTags=[('concept','Concept','المفهوم'),('units','Units','الوحدات'),('algebra','Algebra','الجبر'),('sig-figs','Significant figures','الأرقام المعنوية'),('interpretation','Interpretation','التفسير')];
class ProblemsPage extends ConsumerStatefulWidget {
  const ProblemsPage({super.key,this.slug});
  final String? slug;
  @override
  ConsumerState<ProblemsPage> createState()=>_ProblemsPageState();
}
class _ProblemsPageState extends ConsumerState<ProblemsPage>{
  String track='',query='';int difficulty=0;
  @override
  Widget build(BuildContext context){
    final slug=widget.slug;
    final bank=problemsProvider((track,difficulty));
    final details=slug==null?null:ref.watch(problemProvider(slug));
    final item=details?.asData?.value;
    return StudentPage(route:slug==null?'/app/problems':'/app/problems/$slug',title:item==null?tr(context,'Problem bank','بنك المسائل'):localized(context,item,'title'),entityType:slug==null?null:'problem',entityId:item==null?null:text(item,'id'),children:[
      if(slug==null) ...[
        TextField(onChanged:(v)=>setState(()=>query=normalizeArabicSearch(v)),decoration:InputDecoration(prefixIcon:const Icon(Icons.search),labelText:tr(context,'Search problems','ابحث في المسائل'))),
        Wrap(spacing:12,children:[
          DropdownButton<String>(value:track,items:[for(final (key,en,ar) in const [('','All tracks','جميع المسارات'),('theory','Theory','نظري'),('experimental','Experimental','تجريبي')])DropdownMenuItem(value:key,child:Text(tr(context,en,ar)))],onChanged:(v)=>setState(()=>track=v??'')),
          DropdownButton<int>(value:difficulty,items:[for(var i=0;i<=5;i++)DropdownMenuItem(value:i,child:Text(i==0?tr(context,'All levels','جميع المستويات'):tr(context,'Level $i','المستوى $i'),style:tabular))],onChanged:(v)=>setState(()=>difficulty=v??0)),
        ]),
        AsyncStateView(value:ref.watch(bank),retry:()=>ref.invalidate(bank),data:(rows){final found=rows.where((r)=>normalizeArabicSearch('${r['titleAr']} ${r['titleEn']} ${r['topicSlug']} ${r['year']}').contains(query));return found.isEmpty?EmptyScienceState(title:tr(context,'No matching published problems','لا توجد مسائل منشورة مطابقة'),action:tr(context,'Study a lesson','ادرس درسًا'),onAction:()=>context.go('/app/learn')):Column(children:[for(final r in found)ListTile(title:Text(localized(context,r,'title')),subtitle:Text('${r['topicSlug']} · ${r['year']??'—'} · ${r['difficulty']}',style:tabular),onTap:()=>context.go('/app/problems/${r['slug']}'))]);}),
      ]else AsyncStateView(value:details!,retry:()=>ref.invalidate(problemProvider(slug)),data:(v)=>_Solver(key:ValueKey(slug),problem:v)),
    ]);
  }
}
class _Solver extends ConsumerStatefulWidget {
  const _Solver({super.key,required this.problem});
  final Json problem;
  @override
  ConsumerState<_Solver> createState()=>_SolverState();
}
class _SolverState extends ConsumerState<_Solver>{
  final answers=<String,Json>{};final hints=<String,int>{};final tags=<String>{};final checked=<String>{};
  final scratch=TextEditingController();
  Json? result;bool busy=false;int pane=0;
  @override
  void dispose(){scratch.dispose();super.dispose();}
  @override
  Widget build(BuildContext context){
    final parts=rows(widget.problem['parts']);
    final prompts=ForgeCard(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      SectionHeader(tr(context,'Problem statement','نص المسألة')),
      for(final p in parts) ...[
        MetricPill('(${p['key']})',tr(context,'${p['maxPoints']} pts','${p['maxPoints']} نقطة')),
        SmartMathText(contentText(context,p['prompt'])),
        for(final hint in (p['hints'] is List?p['hints'] as List:const []).take(hints[text(p,'key')]??0)) Padding(padding:const EdgeInsetsDirectional.all(8),child:SmartMathText(contentText(context,hint))),
        if((hints[text(p,'key')]??0)<number(p['hintCount']) && result==null) Align(alignment:AlignmentDirectional.centerStart,child:OutlinedButton.icon(icon:const Icon(Icons.lightbulb_outline),label:Text(tr(context,'Reveal hint · counts as 1','كشف تلميح · يُحسب تلميحًا واحدًا')),onPressed:busy?null:()async{if(await confirmStudent(context,tr(context,'Reveal the next hint?','كشف التلميح التالي؟'))&&mounted)setState(()=>hints.update(text(p,'key'),(v)=>v+1,ifAbsent:()=>1));})),
      ],
    ]));
    final response=ForgeCard(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      SectionHeader(tr(context,'Your work','عملك')),
      TextField(controller:scratch,maxLines:4,decoration:InputDecoration(labelText:tr(context,'Scratchpad (not submitted)','مسودة (لا تُرسل)'))),
      for(final p in parts) _part(p),
      SectionHeader(tr(context,'Error tags','وسوم الأخطاء')),
      Wrap(spacing:6,children:[for(final (key,en,ar) in errorTags)FilterChip(label:Text(tr(context,en,ar)),selected:tags.contains(key),onSelected:busy||result!=null?null:(v)=>setState(()=>v?tags.add(key):tags.remove(key)))]),
      if(result==null) FilledButton(onPressed:busy?null:_submit,child:Text(tr(context,'Submit attempt','إرسال المحاولة'))) else ...[
        MetricPill(tr(context,'Self-assessed score','التقييم الذاتي'),'${result!['selfScore']} / ${result!['maxScore']}'),
        Text(tr(context,'Rubric and solution are released after submission.','يظهر معيار التصحيح والحل بعد الإرسال.')),
        for(final p in rows(result!['revealed'])) ...[
          SectionHeader('(${p['key']})'),SmartMathText(contentText(context,p['solution'])),
          for(final item in rows(p['rubric'])) CheckboxListTile(value:checked.contains('${p['key']}:${item['key']??item.hashCode}'),onChanged:(v)=>setState((){final id='${p['key']}:${item['key']??item.hashCode}';if(v==true){checked.add(id);}else{checked.remove(id);}}),title:Text(_criterion(context,item)),subtitle:Text('${item['points']??'—'}',style:tabular)),
        ],
      ],
    ]));
    return LayoutBuilder(builder:(context,c)=>c.maxWidth>=810?Row(crossAxisAlignment:CrossAxisAlignment.start,children:[Expanded(child:prompts),const SizedBox(width:12),Expanded(child:response)]):Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[SegmentedButton<int>(segments:[ButtonSegment(value:0,label:Text(tr(context,'Problem','المسألة'))),ButtonSegment(value:1,label:Text(tr(context,'Workspace','مساحة الحل')))],selected:{pane},onSelectionChanged:(v)=>setState(()=>pane=v.first)),const SizedBox(height:12),IndexedStack(index:pane,sizing:StackFit.loose,children:[prompts,response])]));
  }
  String _criterion(BuildContext context,Json item){for(final field in ['criterion','label','description','text']){final value=contentText(context,item[field]);if(value.isNotEmpty)return value;}return tr(context,'Rubric criterion','معيار التصحيح');}
  Widget _part(Json p){
    final id=text(p,'key');final answer=answers[id]??={};
    final raw=text(answer,'value');
    final revealed=rows(result?['revealed']).where((r)=>r['key']==id).firstOrNull;
    final key=object(revealed?['answer']);
    final expected=double.tryParse(text(key,'value'));
    final tolerance=number(key['tolerancePercent']).toDouble();
    final sig=number(key['sigFigs']).toInt();
    final grade=expected==null||raw.isEmpty?null:gradeNumericAnswer(answer:raw,expected:expected,tolerancePercent:tolerance,unit:text(answer,'unit'),expectedUnit:text(key,'unit'),significantFigures:sig>0?sig:null);
    return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      SectionHeader('($id)'),
      Wrap(spacing:10,runSpacing:8,children:[
        SizedBox(width:150,child:TextFormField(initialValue:raw,enabled:!busy&&result==null,maxLength:64,onChanged:(v)=>setState(()=>answer['value']=numericText(v)),style:tabular,decoration:InputDecoration(labelText:tr(context,'Numeric result','النتيجة العددية'),counterText:''))),
        SizedBox(width:100,child:TextFormField(initialValue:text(answer,'unit'),enabled:!busy&&result==null,maxLength:64,onChanged:(v)=>answer['unit']=v,decoration:InputDecoration(labelText:tr(context,'Unit','الوحدة'),counterText:''))),
      ]),
      if(raw.isNotEmpty&&validNumeric(raw))MetricPill(tr(context,'Significant figures','الأرقام المعنوية'),'${countSignificantFigures(raw)}'),
      if(grade!=null) Wrap(spacing:6,children:[Chip(label:Text(grade.numericMatch?tr(context,'Within tolerance','ضمن السماحية'):tr(context,'Outside tolerance','خارج السماحية'))),if(grade.unitWarning)Chip(label:Text(tr(context,'Check unit','تحقق من الوحدة'))),if(grade.sigFigWarning)Chip(label:Text(tr(context,'Check significant figures','تحقق من الأرقام المعنوية')))]),
    ]);
  }
  Future<void> _submit() async {
    if(answers.values.any((v)=>!validNumeric(text(v,'value')))){notice(context,tr(context,'Correct invalid numeric inputs.','صحح المدخلات العددية غير الصالحة.'));return;}
    final max=number(widget.problem['maxPoints']);
    final self=await studentInput(context,tr(context,'Self-assessed points (0–$max)','نقاط التقييم الذاتي (٠–$max)'),maxLength:20);
    if(!mounted||self==null)return;
    final score=double.tryParse(numericText(self));
    if(score==null||!score.isFinite||score<0||score>max){notice(context,tr(context,'Enter a score within the displayed range.','أدخل نقاطًا ضمن النطاق المعروض.'));return;}
    setState(()=>busy=true);
    await studentAction(context,()async{
      final response=await ref.read(studentApiProvider).attempt(text(widget.problem,'id'),{'answers':{for(final e in answers.entries)e.key:{if(text(e.value,'value').isNotEmpty)'value':e.value['value'],if(text(e.value,'unit').isNotEmpty)'unit':e.value['unit']}},'selfScore':score,'hintsUsed':hints.values.fold<int>(0,(a,b)=>a+b),'errorTags':tags.toList()});
      if(mounted){setState(()=>result=response);ref.invalidate(summaryProvider);}
    });
    if(mounted)setState(()=>busy=false);
  }
}
