import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/l10n/locale.dart';
import '../../core/learning/arabic_normalizer.dart';
import '../../core/widgets/smart_math_text.dart';
import '../ai_assistant/ai_context.dart';
import '../student_shared/student_api.dart';
import '../student_shared/student_content.dart';
import '../student_shared/student_widgets.dart';

final lessonsProvider=FutureProvider.autoDispose<List<Json>>((ref)=>ref.watch(studentApiProvider).lessons({'limit':100}));
final bookmarksProvider=FutureProvider.autoDispose<List<Json>>((ref)=>ref.watch(studentApiProvider).bookmarks());
final _lesson=FutureProvider.autoDispose.family<Json,String>((ref,slug)=>ref.watch(studentApiProvider).lesson(slug));
class LearnPage extends ConsumerStatefulWidget {
  const LearnPage({super.key,this.slug});
  final String? slug;
  @override
  ConsumerState<LearnPage> createState()=>_LearnPageState();
}
class _LearnPageState extends ConsumerState<LearnPage>{
  String selection='',query='';
  bool busy=false;
  final sections=<int,GlobalKey>{};
  @override
  Widget build(BuildContext context){
    final slug=widget.slug;
    final all=ref.watch(lessonsProvider);
    final details=slug==null?null:ref.watch(_lesson(slug));
    final title=details?.asData?.value;
    return StudentPage(route:slug==null?'/app/learn':'/app/learn/$slug',title:title==null?tr(context,'Syllabus','المنهج'):localized(context,title,'title'),entityType:slug==null?null:'lesson',entityId:title==null?null:text(title,'id'),selectedText:selection.isEmpty?null:selection,children:[
      if(slug==null) ...[
        TextField(onChanged:(v)=>setState(()=>query=normalizeArabicSearch(v)),decoration:InputDecoration(prefixIcon:const Icon(Icons.search),labelText:tr(context,'Search syllabus','ابحث في المنهج'))),
        AsyncStateView(value:all,retry:()=>ref.invalidate(lessonsProvider),data:(items){
          final groups=<String,List<Json>>{};
          for(final lesson in items){if(normalizeArabicSearch('${lesson['titleEn']} ${lesson['titleAr']} ${lesson['topicSlug']}').contains(query))(groups[text(lesson,'topicSlug')]??=[]).add(lesson);}
          return groups.isEmpty?EmptyScienceState(title:tr(context,'No matching published lessons','لا توجد دروس منشورة مطابقة'),action:tr(context,'Open virtual lab','افتح المختبر'),onAction:()=>context.go('/app/lab')):Column(children:[for(final group in groups.entries)ExpansionTile(initiallyExpanded:true,title:Text(group.key),children:[for(final lesson in group.value)ListTile(title:Text(localized(context,lesson,'title')),subtitle:LinearProgressIndicator(value:number(lesson['progress']).clamp(0,100)/100,minHeight:2),onTap:()=>context.go('/app/learn/${text(lesson,'slug')}'))])]);
        }),
      ] else AsyncStateView(value:details!,retry:()=>ref.invalidate(_lesson(slug)),data:(lesson)=>_reader(lesson,all.asData?.value??const [])),
    ]);
  }
  Widget _reader(Json lesson,List<Json> all){
    final slug=widget.slug!, id=text(lesson,'id');
    final body=localized(context,lesson,'body');
    final lines=body.split(RegExp(r'\n(?=#{1,6}\s)'));
    final headings=<int,String>{for(var i=0;i<lines.length;i++) if(lines[i].startsWith('#'))i:lines[i].split('\n').first.replaceFirst(RegExp(r'^#+\s*'),'')};
    final saved=ref.watch(bookmarksProvider);
    final bookmark=(saved.asData?.value??const <Json>[]).where((row)=>row['entityId']==id&&row['entityType']=='lesson').firstOrNull;
    final index=all.indexWhere((row)=>row['slug']==slug);
    final reading=Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      LinearProgressIndicator(value:number(lesson['progress']).clamp(0,100)/100,minHeight:2),
      Wrap(spacing:8,children:[
        TextButton(onPressed:()=>context.go('/app/learn'),child:Text(tr(context,'Syllabus','المنهج'))),
        OutlinedButton.icon(onPressed:busy||saved.asData==null?null:()=>_action(()async{final api=ref.read(studentApiProvider);if(bookmark==null){await api.bookmark({'entityType':'lesson','entityId':id});}else{await api.deleteBookmark(text(bookmark,'id'));}if(mounted)ref.invalidate(bookmarksProvider);}),icon:Icon(bookmark==null?Icons.bookmark_border:Icons.bookmark),label:Text(bookmark==null?tr(context,'Bookmark','حفظ إشارة'):tr(context,'Remove bookmark','إزالة الإشارة'))),
        if(saved.hasError)Text(studentError(context,saved.error!)),
      ]),
      if(body.trim().isEmpty)EmptyScienceState(title:tr(context,'Lesson text unavailable','نص الدرس غير متاح')),
      SelectionArea(onSelectionChanged:(v){final next=v?.plainText??'';if(selection!=next)setState(()=>selection=next);},child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[for(var i=0;i<lines.length;i++)Padding(key:sections.putIfAbsent(i,GlobalKey.new),padding:const EdgeInsetsDirectional.symmetric(vertical:8),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[if(headings[i]!=null)SectionHeader(headings[i]!),SmartMathText(headings[i]==null?lines[i]:lines[i].split('\n').skip(1).join('\n'))]))])),
      Wrap(spacing:8,children:[
        FilledButton(onPressed:busy||lesson['completed']==true?null:()=>_action(()async{await ref.read(studentApiProvider).progress(id,100);if(mounted){ref.invalidate(_lesson(slug));ref.invalidate(lessonsProvider);ref.invalidate(summaryProvider);}}),child:Text(lesson['completed']==true?tr(context,'Completed','مكتمل'):tr(context,'Mark complete','وضع علامة مكتمل'))),
        if(index>0)TextButton(onPressed:()=>context.go('/app/learn/${text(all[index-1],'slug')}'),child:Text(tr(context,'Previous','السابق'))),
        if(index>=0&&index+1<all.length)TextButton(onPressed:()=>context.go('/app/learn/${text(all[index+1],'slug')}'),child:Text(tr(context,'Next','التالي'))),
      ]),
    ]);
    Widget toc()=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[SectionHeader(tr(context,'On this page','في هذه الصفحة')),for(final e in headings.entries)TextButton(onPressed:(){final target=sections[e.key]?.currentContext;if(target!=null)Scrollable.ensureVisible(target,duration:forgeMotion);},child:Text(e.value))]);
    return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      if(selection.isNotEmpty) Wrap(spacing:8,children:[ActionChip(label:Text(tr(context,'Ask AI','اسأل الذكاء الاصطناعي')),onPressed:()=>ref.read(aiOpenProvider.notifier).state=true),ActionChip(label:Text(tr(context,'Save note','احفظ ملاحظة')),onPressed:busy?null:(){final note=selection;_action(()async{await ref.read(studentApiProvider).saveNote({'lessonId':id,'body':note.length>20000?note.substring(0,20000):note});if(mounted)notice(context,tr(context,'Note saved','تم حفظ الملاحظة'));});})]),
      LayoutBuilder(builder:(context,c)=>c.maxWidth>=940&&headings.isNotEmpty?Row(crossAxisAlignment:CrossAxisAlignment.start,children:[Expanded(child:Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:740),child:reading))),const SizedBox(width:16),SizedBox(width:185,child:toc())]):Column(children:[if(headings.isNotEmpty)ExpansionTile(title:Text(tr(context,'Contents','المحتويات')),children:[toc()]),Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:740),child:reading))])),
    ]);
  }
  Future<void> _action(Future<void> Function() action) async {
    setState(()=>busy=true);
    await studentAction(context,action);
    if(mounted)setState(()=>busy=false);
  }
}
