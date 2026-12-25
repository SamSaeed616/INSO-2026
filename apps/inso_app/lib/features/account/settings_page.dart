import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/database/app_db.dart';
import '../../core/l10n/locale.dart';
import '../../core/network/api_client.dart';
import '../auth/auth_controller.dart';
import '../student_shared/student_api.dart';
import '../student_shared/student_content.dart';
import '../student_shared/student_widgets.dart';
import '../virtual_lab/lab_tools.dart';

final studentFontScale=StateProvider<double>((ref)=>1);
final _sessions=FutureProvider.autoDispose<List<Json>>((ref)=>ref.watch(studentApiProvider).sessions());
class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});
  @override
  ConsumerState<SettingsPage> createState()=>_SettingsPageState();
}
class _SettingsPageState extends ConsumerState<SettingsPage>{
  final pending=<String>{};
  bool deleting=false;
  @override
  Widget build(BuildContext context){
    final user=ref.watch(authProvider).asData?.value?.user;
    return StudentPage(route:'/app/settings',title:tr(context,'Settings','الإعدادات'),children:[
      ForgeCard(child:ListTile(leading:const Icon(Icons.account_circle_outlined),title:Text(user?.name??''),subtitle:Text(user?.email??''))),
      SectionHeader(tr(context,'Appearance','المظهر')),
      ForgeCard(child:Column(children:[
        ListTile(title:Text(tr(context,'Language','اللغة')),trailing:OutlinedButton(onPressed:()=>ref.read(localeProvider.notifier).toggle(),child:Text(tr(context,'العربية','English')))),
        ListTile(title:Text(tr(context,'Theme','المظهر')),trailing:OutlinedButton(onPressed:()=>ref.read(themeProvider.notifier).toggle(Theme.of(context).brightness),child:Text(Theme.of(context).brightness==Brightness.dark?tr(context,'Dark','داكن'):tr(context,'Light','فاتح')))),
        ListTile(title:Text(tr(context,'Workspace font scale','حجم خط مساحة الدراسة')),subtitle:Slider(min:1,max:1.3,divisions:3,value:ref.watch(studentFontScale),label:'${(ref.watch(studentFontScale)*100).round()}%',onChanged:(v)=>ref.read(studentFontScale.notifier).state=v,onChangeEnd:(v)=>studentAction(context,()async{await SharedPreferencesAsync().setDouble('inso_student_font_scale',v);}))),
      ])),
      SectionHeader(tr(context,'AI defaults','الإعدادات الافتراضية للذكاء الاصطناعي')),
      EmptyScienceState(title:tr(context,'No editable AI defaults are available','لا تتوفر إعدادات افتراضية قابلة للتعديل')),
      SectionHeader(tr(context,'Security','الأمان')),
      Wrap(spacing:8,children:[OutlinedButton(onPressed:()=>context.push('/change-password'),child:Text(tr(context,'Change password','غيّر كلمة المرور'))),OutlinedButton(onPressed:()=>studentAction(context,()async{final data=await ref.read(studentApiProvider).accountExport();if(context.mounted)await copyText(context,const JsonEncoder.withIndent('  ').convert(data));}),child:Text(tr(context,'Copy account export (JSON)','انسخ تصدير الحساب (JSON)')))]),
      SectionHeader(tr(context,'Active sessions','الجلسات النشطة')),
      AsyncStateView(value:ref.watch(_sessions),retry:()=>ref.invalidate(_sessions),data:(items)=>items.isEmpty?EmptyScienceState(title:tr(context,'No active sessions','لا توجد جلسات نشطة')):Column(children:[for(final item in items)ListTile(title:Text(text(item,'userAgent').isEmpty?tr(context,'Unknown device','جهاز غير معروف'):text(item,'userAgent'),maxLines:2,overflow:TextOverflow.ellipsis),subtitle:Text(text(item,'lastSeenAt').split('T').first,style:tabular),trailing:item['current']==true?Chip(label:Text(tr(context,'Current','الحالية'))):TextButton(onPressed:pending.contains(text(item,'id'))?null:()=>_revoke(text(item,'id')),child:Text(tr(context,'Revoke','إلغاء'))))])),
      SectionHeader(tr(context,'Delete account','حذف الحساب')),
      Align(alignment:AlignmentDirectional.centerStart,child:OutlinedButton(onPressed:deleting||user?.role=='SUPER_ADMIN'?null:_delete,child:Text(tr(context,'Permanently delete account','احذف الحساب نهائيًا')))),
    ]);
  }
  Future<void> _revoke(String id) async {
    if(!await confirmStudent(context,tr(context,'Revoke this session?','إلغاء هذه الجلسة؟'))||!mounted)return;
    setState(()=>pending.add(id));
    await studentAction(context,()async{await ref.read(studentApiProvider).revoke(id);if(mounted)ref.invalidate(_sessions);});
    if(mounted)setState(()=>pending.remove(id));
  }
  Future<void> _delete() async {
    if(!await confirmStudent(context,tr(context,'Permanently delete your account?','حذف حسابك نهائيًا؟'),content:tr(context,'This cannot be undone. Your study data will be removed.','لا يمكن التراجع. ستُحذف بيانات دراستك.'),action:tr(context,'Continue to password','المتابعة لإدخال كلمة المرور'))||!mounted)return;
    final password=await studentInput(context,tr(context,'Confirm with your password','أكّد بكلمة المرور'),password:true,maxLength:128);
    if(!mounted||password==null||password.isEmpty)return;
    final owner=ref.read(authProvider).asData?.value?.user.id;
    setState(()=>deleting=true);
    await studentAction(context,()async{
      final db=ref.read(appDbProvider);
      await ref.read(studentApiProvider).deleteAccount(password);
      try{if(owner!=null)await db.clearAccount(owner);}catch(_){}
      try{await sessionStorage.delete(key:sessionKey);}catch(_){}
      if(mounted){ref.invalidate(authProvider);context.go('/login');}
    });
    if(mounted)setState(()=>deleting=false);
  }
}
