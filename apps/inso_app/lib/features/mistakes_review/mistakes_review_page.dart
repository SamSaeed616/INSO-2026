import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/l10n/locale.dart';
import '../../core/learning/sm2_scheduler.dart';
import '../../core/widgets/smart_math_text.dart';
import '../problems/problems_page.dart';
import '../student_shared/student_api.dart';
import '../student_shared/student_content.dart';
import '../student_shared/student_widgets.dart';

final _mistakes=FutureProvider.autoDispose<List<Json>>((ref)=>ref.watch(studentApiProvider).mistakes());
final _due=FutureProvider.autoDispose<List<Json>>((ref)=>ref.watch(studentApiProvider).due());
class MistakesPage extends ConsumerStatefulWidget {
  const MistakesPage({super.key});
  @override
  ConsumerState<MistakesPage> createState()=>_MistakesPageState();
}
class _MistakesPageState extends ConsumerState<MistakesPage>{
  bool unresolved=true;String tag='';final pending=<String>{};
  @override
  Widget build(BuildContext context)=>StudentPage(route:'/app/mistakes',title:tr(context,'Mistake vault','سجل الأخطاء'),children:[
    Wrap(spacing:8,children:[FilterChip(label:Text(tr(context,'Unresolved only','غير المعالجة فقط')),selected:unresolved,onSelected:(v)=>setState(()=>unresolved=v)),for(final (key,en,ar) in errorTags)ChoiceChip(label:Text(tr(context,en,ar)),selected:tag==key,onSelected:(v)=>setState(()=>tag=v?key:''))]),
    AsyncStateView(value:ref.watch(_mistakes),retry:()=>ref.invalidate(_mistakes),data:(items){
      final visible=items.where((r){final m=object(r['mistake']);return (!unresolved||m['resolved']!=true)&&(tag.isEmpty||(m['errorTags'] is List&&(m['errorTags'] as List).contains(tag)));});
      return visible.isEmpty?EmptyScienceState(title:tr(context,'No matching mistakes','لا توجد أخطاء مطابقة'),action:tr(context,'Open problem bank','افتح بنك المسائل'),onAction:()=>context.go('/app/problems')):Column(children:[for(final row in visible) _tile(object(row['mistake']),object(row['problem']))]);
    }),
  ]);
  Widget _tile(Json m,Json p){final id=text(m,'id');final resolved=m['resolved']==true;return Padding(padding:const EdgeInsetsDirectional.only(top:8),child:ForgeCard(child:ListTile(title:Text(localized(context,p,'title')),subtitle:Text((m['errorTags'] is List?m['errorTags'] as List:const []).join(' · ')),onTap:()=>context.go('/app/problems/${p['slug']}'),trailing:Switch(value:resolved,onChanged:pending.contains(id)?null:(v)async{setState(()=>pending.add(id));await studentAction(context,()async{await ref.read(studentApiProvider).resolve(id,v);if(mounted){ref.invalidate(_mistakes);ref.invalidate(summaryProvider);}});if(mounted)setState(()=>pending.remove(id));}))));}
}
class ReviewPage extends ConsumerWidget{
  const ReviewPage({super.key});
  @override
  Widget build(BuildContext context,WidgetRef ref)=>StudentPage(route:'/app/review',title:tr(context,'Spaced review','المراجعة المتباعدة'),children:[
    AsyncStateView(value:ref.watch(_due),retry:()=>ref.invalidate(_due),data:(items)=>items.isEmpty?EmptyScienceState(title:tr(context,'No reviews due','لا توجد مراجعات مستحقة'),action:tr(context,'Practice a problem','تدرّب على مسألة'),onAction:()=>context.go('/app/problems')):_ReviewCard(key:ValueKey(object(items.first['review'])['id']),row:items.first,count:items.length)),
  ]);
}
class _ReviewCard extends ConsumerStatefulWidget{
  const _ReviewCard({super.key,required this.row,required this.count});
  final Json row;final int count;
  @override
  ConsumerState<_ReviewCard> createState()=>_ReviewCardState();
}
class _ReviewCardState extends ConsumerState<_ReviewCard>{
  bool flipped=false,busy=false;
  @override
  Widget build(BuildContext context){
    final p=object(widget.row['problem']),r=object(widget.row['review']);final slug=text(p,'slug');
    final state=(repetitions:number(r['repetitions']).toInt(),intervalDays:number(r['intervalDays']).toInt(),easeMilli:math.max(1300,number(r['easeFactor']).toInt()),lapses:number(r['lapses']).toInt());
    final problem=ref.watch(problemProvider(slug));
    return ForgeCard(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      MetricPill(tr(context,'Due in queue','المستحق في القائمة'),'${widget.count}'),SectionHeader(localized(context,p,'title')),
      AnimatedSwitcher(duration:MediaQuery.disableAnimationsOf(context)?Duration.zero:forgeMotion,transitionBuilder:(child,a)=>FadeTransition(opacity:a,child:child),child:flipped?Column(key:const ValueKey(true),crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text(tr(context,'Rate how well you recalled your approach.','قيّم مدى تذكرك لطريقة الحل.')),
        TextButton(onPressed:()=>context.go('/app/problems/$slug'),child:Text(tr(context,'Rework in solver','أعد الحل'))),
        Wrap(spacing:8,children:[for(final (q,en,ar) in const [(1,'Again','مجدّدًا'),(3,'Hard','صعب'),(4,'Good','جيد'),(5,'Easy','سهل')])OutlinedButton(onPressed:busy?null:()=>_rate(text(r,'id'),q),child:Text(tr(context,'$en · ${scheduleReview(state,q,DateTime.now()).state.intervalDays} d','$ar · ${scheduleReview(state,q,DateTime.now()).state.intervalDays} يوم'),style:tabular))]),
      ]):Column(key:const ValueKey(false),crossAxisAlignment:CrossAxisAlignment.start,children:[
        AsyncStateView(value:problem,retry:()=>ref.invalidate(problemProvider(slug)),data:(v)=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[for(final part in rows(v['parts']))SmartMathText(contentText(context,part['prompt']))])),
        FilledButton(onPressed:problem.hasValue?()=>setState(()=>flipped=true):null,child:Text(tr(context,'Flip to rate','اقلب البطاقة للتقييم'))),
      ])),
    ]));
  }
  Future<void> _rate(String id,int quality) async {setState(()=>busy=true);await studentAction(context,()async{await ref.read(studentApiProvider).rate(id,quality);if(mounted){ref.invalidate(_due);ref.invalidate(summaryProvider);}});if(mounted)setState(()=>busy=false);}
}
