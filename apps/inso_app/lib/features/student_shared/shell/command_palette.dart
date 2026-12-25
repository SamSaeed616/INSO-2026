import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/l10n/locale.dart';
import '../../../core/learning/arabic_normalizer.dart';

typedef Destination = ({String path, String en, String ar, IconData icon});
const destinations = <Destination>[
  (path:'/app',en:'Dashboard',ar:'لوحة الدراسة',icon:Icons.dashboard_outlined),
  (path:'/app/learn',en:'Learn',ar:'الدروس',icon:Icons.menu_book),
  (path:'/app/problems',en:'Problems',ar:'المسائل',icon:Icons.functions),
  (path:'/app/lab',en:'Virtual lab',ar:'المختبر الافتراضي',icon:Icons.science_outlined),
  (path:'/app/exam',en:'Exam',ar:'الاختبار',icon:Icons.timer_outlined),
  (path:'/app/mistakes',en:'Mistakes',ar:'الأخطاء',icon:Icons.fact_check_outlined),
  (path:'/app/review',en:'Review',ar:'المراجعة',icon:Icons.style_outlined),
  (path:'/app/analytics',en:'Analytics',ar:'التحليلات',icon:Icons.insights),
  (path:'/app/notes',en:'Notes',ar:'الملاحظات',icon:Icons.notes),
  (path:'/app/billing',en:'Billing',ar:'الاشتراك',icon:Icons.receipt_long),
  (path:'/app/cohort',en:'Cohort',ar:'المجموعة',icon:Icons.group_outlined),
  (path:'/app/settings',en:'Settings',ar:'الإعدادات',icon:Icons.settings_outlined),
];
const labNames = [
  ('Gamma attenuation','توهين غاما'), ('Inverse square','التربيع العكسي'),
  ('Half-life','عمر النصف'), ('Uncertainty','عدم اليقين'), ('Units & constants','الوحدات والثوابت'),
];
String labName(BuildContext context,int i) => tr(context,labNames[i].$1,labNames[i].$2);
Future<void> openPalette(BuildContext context) async {
  final router = GoRouter.of(context);
  var query = '';
  final items = [...destinations, for (var i=0;i<labNames.length;i++)
    (path:'/app/lab?tab=$i', en:labNames[i].$1, ar:labNames[i].$2, icon:Icons.science_outlined)];
  final route = await showDialog<String>(context:context,builder:(context)=>StatefulBuilder(builder:(context,setState){
    final matches = items.where((d)=>normalizeArabicSearch('${d.en} ${d.ar} ${d.path}').contains(query)).toList();
    return Dialog(child:SizedBox(width:540,height:460,child:Padding(padding:const EdgeInsetsDirectional.all(16),child:Column(children:[
      TextField(autofocus:true,onChanged:(v)=>setState(()=>query=normalizeArabicSearch(v)),onSubmitted:(_){if(matches.isNotEmpty) Navigator.pop(context,matches.first.path);},decoration:InputDecoration(prefixIcon:const Icon(Icons.search),hintText:tr(context,'Find a page or lab','ابحث عن صفحة أو مختبر'))),
      Expanded(child:ListView(children:[for(final d in matches) ListTile(leading:Icon(d.icon),title:Text(tr(context,d.en,d.ar)),onTap:()=>Navigator.pop(context,d.path))])),
    ]))));
  }));
  if (route != null && context.mounted) router.go(route);
}
