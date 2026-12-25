import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/l10n/locale.dart';
import '../auth/auth_controller.dart';
import '../learn/learn_page.dart';
import '../student_shared/student_api.dart';
import '../student_shared/student_content.dart';
import '../student_shared/student_widgets.dart';
import '../virtual_lab/lab_tools.dart';

final _notes=FutureProvider.autoDispose<List<Json>>((ref)=>ref.watch(studentApiProvider).notes());
final _billing=FutureProvider.autoDispose<Json>((ref)=>ref.watch(studentApiProvider).billing());
final _coach=FutureProvider.autoDispose.family<Json,String>((ref,id)=>ref.watch(studentApiProvider).cohort(id));

class NotesPage extends ConsumerWidget {
  const NotesPage({super.key});
  @override
  Widget build(BuildContext context,WidgetRef ref)=>StudentPage(route:'/app/notes',title:tr(context,'Notes & bookmarks','الملاحظات والإشارات'),children:[
    Align(alignment:AlignmentDirectional.centerStart,child:FilledButton.icon(onPressed:()async{final value=await studentInput(context,tr(context,'New note','ملاحظة جديدة'),maxLength:20000,lines:5);if(!context.mounted||value==null||value.isEmpty)return;await studentAction(context,()async{await ref.read(studentApiProvider).saveNote({'body':value});if(context.mounted)ref.invalidate(_notes);});},icon:const Icon(Icons.add),label:Text(tr(context,'New note','ملاحظة جديدة')))),
    SectionHeader(tr(context,'Notes','الملاحظات')),
    AsyncStateView(value:ref.watch(_notes),retry:()=>ref.invalidate(_notes),data:(items)=>items.isEmpty?EmptyScienceState(title:tr(context,'No saved notes','لا توجد ملاحظات محفوظة')):Column(children:[for(final item in items)ListTile(title:Text(text(item,'body'),maxLines:3,overflow:TextOverflow.ellipsis),subtitle:Text(text(item,'updatedAt').split('T').first,style:tabular),onTap:()async{final value=await studentInput(context,tr(context,'Edit note','تعديل الملاحظة'),initial:text(item,'body'),maxLength:20000,lines:5);if(!context.mounted||value==null||value.isEmpty)return;await studentAction(context,()async{await ref.read(studentApiProvider).saveNote({'body':value},id:text(item,'id'));if(context.mounted)ref.invalidate(_notes);});},trailing:IconButton(tooltip:tr(context,'Delete note','حذف الملاحظة'),icon:const Icon(Icons.delete_outline),onPressed:()async{if(!await confirmStudent(context,tr(context,'Delete this note?','حذف هذه الملاحظة؟'))||!context.mounted)return;await studentAction(context,()async{await ref.read(studentApiProvider).deleteNote(text(item,'id'));if(context.mounted)ref.invalidate(_notes);});}))])),
    SectionHeader(tr(context,'Bookmarks','الإشارات المرجعية')),
    AsyncStateView(value:ref.watch(bookmarksProvider),retry:()=>ref.invalidate(bookmarksProvider),data:(items)=>items.isEmpty?EmptyScienceState(title:tr(context,'No bookmarks','لا توجد إشارات مرجعية')):Column(children:[for(final item in items)ListTile(leading:const Icon(Icons.bookmark_outline),title:Text(item['entityType']=='lesson'?tr(context,'Bookmarked lesson','درس محفوظ'):tr(context,'Bookmarked problem','مسألة محفوظة')),subtitle:Text(text(item,'createdAt').split('T').first,style:tabular),trailing:IconButton(tooltip:tr(context,'Remove bookmark','إزالة الإشارة'),icon:const Icon(Icons.bookmark_remove_outlined),onPressed:()async{if(!await confirmStudent(context,tr(context,'Remove bookmark?','إزالة الإشارة؟'))||!context.mounted)return;await studentAction(context,()async{await ref.read(studentApiProvider).deleteBookmark(text(item,'id'));if(context.mounted)ref.invalidate(bookmarksProvider);});}))])),
  ]);
}

class BillingPage extends ConsumerStatefulWidget {
  const BillingPage({super.key});
  @override
  ConsumerState<BillingPage> createState()=>_BillingPageState();
}
class _BillingPageState extends ConsumerState<BillingPage>{
  bool busy=false;
  @override
  Widget build(BuildContext context)=>StudentPage(route:'/app/billing',title:tr(context,'Billing','الاشتراك'),children:[
    AsyncStateView(value:ref.watch(_billing),retry:()=>ref.invalidate(_billing),data:(row){final plan=object(row['plan']);return plan.isEmpty?EmptyScienceState(title:tr(context,'No active plan','لا توجد باقة نشطة')):ForgeCard(child:ListTile(title:Text(localized(context,plan,'name')),subtitle:Text(text(row,'planExpiresAt').split('T').first,style:tabular)));}),
    SectionHeader(tr(context,'Coupons','القسائم')),
    Align(alignment:AlignmentDirectional.centerStart,child:FilledButton(onPressed:busy?null:_redeem,child:Text(tr(context,'Redeem coupon','استخدم قسيمة')))),
  ]);
  Future<void> _redeem() async {final code=await studentInput(context,tr(context,'Coupon code','رمز القسيمة'),maxLength:100);if(!mounted||code==null||code.isEmpty)return;setState(()=>busy=true);await studentAction(context,()async{await ref.read(studentApiProvider).redeem(code);if(mounted){ref.invalidate(_billing);notice(context,tr(context,'Coupon redeemed','تم استخدام القسيمة'));}});if(mounted)setState(()=>busy=false);}
}

class CohortPage extends ConsumerStatefulWidget {
  const CohortPage({super.key});
  @override
  ConsumerState<CohortPage> createState()=>_CohortPageState();
}
class _CohortPageState extends ConsumerState<CohortPage>{
  Json? created,joined;
  bool busy=false,share=false;
  @override
  Widget build(BuildContext context){
    final coach=ref.watch(authProvider).asData?.value?.role=='COACH';
    return StudentPage(route:'/app/cohort',title:tr(context,'Cohorts','المجموعات'),children:[
      if(created==null&&joined==null)EmptyScienceState(title:tr(context,'No cohort selected','لم تُحدد مجموعة'),detail:tr(context,'Enter an invite code to join. The server does not provide a membership list.','أدخل رمز دعوة للانضمام. لا يوفر الخادم قائمة العضويات.')),
      SwitchListTile(value:share,onChanged:busy?null:(v)=>setState(()=>share=v),title:Text(tr(context,'Share progress with the coach','شارك تقدّمك مع المدرب'))),
      Wrap(spacing:8,children:[FilledButton(onPressed:busy?null:()=>_send(false),child:Text(tr(context,'Join with invite code','انضم برمز دعوة'))),if(coach)OutlinedButton(onPressed:busy?null:()=>_send(true),child:Text(tr(context,'Create cohort','أنشئ مجموعة')))]),
      if(joined!=null)SectionHeader(tr(context,'Joined: ${text(joined!,'name')}','انضممت إلى: ${text(joined!,'name')}')),
      if(created!=null)ForgeCard(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[SectionHeader(text(created!,'name')),SelectableText(text(created!,'inviteCode'),style:tabular),TextButton(onPressed:()=>copyText(context,text(created!,'inviteCode')),child:Text(tr(context,'Copy invite code','انسخ رمز الدعوة')))])),
      if(coach&&created!=null)_summary(text(created!,'id')),
    ]);
  }
  Widget _summary(String id)=>AsyncStateView(value:ref.watch(_coach(id)),retry:()=>ref.invalidate(_coach(id)),data:(data)=>ForgeCard(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[MetricPill(tr(context,'Members sharing progress','الأعضاء المشاركون تقدّمهم'),'${data['total']}'),if(rows(data['members']).isEmpty)EmptyScienceState(title:tr(context,'No members yet','لا يوجد أعضاء بعد')),for(final member in rows(data['members']))ListTile(title:Text(text(member,'name')),subtitle:Text(tr(context,'${member['lessonsCompleted']} lessons · ${member['attempts']} attempts · ${member['examsSubmitted']} exams','${member['lessonsCompleted']} دروس · ${member['attempts']} محاولات · ${member['examsSubmitted']} اختبارات'),style:tabular))])));
  Future<void> _send(bool create) async {
    final value=await studentInput(context,create?tr(context,'Cohort name','اسم المجموعة'):tr(context,'Invite code','رمز الدعوة'),maxLength:create?150:100);
    if(!mounted||value==null||value.isEmpty)return;setState(()=>busy=true);
    await studentAction(context,()async{final api=ref.read(studentApiProvider);final data=create?await api.createCohort(value):await api.joinCohort(value,shareProgress:share);if(mounted)setState((){if(create){created=data;}else{joined=data;}});});
    if(mounted)setState(()=>busy=false);
  }
}
