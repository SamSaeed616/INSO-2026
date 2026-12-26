import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../account/settings_page.dart';
import '../../../core/l10n/locale.dart';
import '../../../core/widgets/science_background.dart';
import '../../auth/auth_controller.dart';
import '../student_api.dart';
import '../student_widgets.dart';
import 'command_palette.dart';

class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key,required this.path,required this.child});
  final String path;
  final Widget child;
  @override
  ConsumerState<AppShell> createState()=>_AppShellState();
}
class _AppShellState extends ConsumerState<AppShell> {
  final scaffold=GlobalKey<ScaffoldState>();
  bool compact=false, palette=false, signingOut=false;
  Future<void> _palette() async {
    if(palette)return;
    palette=true;
    try {await openPalette(context);} finally {palette=false;}
  }
  @override
  void initState(){super.initState(); HardwareKeyboard.instance.addHandler(_key); _restoreScale();}
  Future<void> _restoreScale() async {
    try {
      final saved=await SharedPreferencesAsync().getDouble('inso_student_font_scale');
      if(mounted&&saved!=null&&saved.isFinite&&ref.read(studentFontScale)==1) ref.read(studentFontScale.notifier).state=saved.clamp(1,1.3);
    } catch (_) {}
  }
  @override
  void dispose(){HardwareKeyboard.instance.removeHandler(_key);super.dispose();}
  bool _key(KeyEvent event){
    final kb=HardwareKeyboard.instance;
    if(event is KeyDownEvent && event.logicalKey==LogicalKeyboardKey.keyK && (kb.isControlPressed||kb.isMetaPressed)){
      _palette();return true;
    }
    return false;
  }
  bool selected(Destination d)=>widget.path==d.path || (d.path!='/app' && widget.path.startsWith('${d.path}/'));
  Widget nav(bool collapsed,bool drawer)=>ListView(padding:const EdgeInsetsDirectional.all(8),children:[
    if(!collapsed) const ListTile(title:Text('INSO Forge')),
    for(final (start,end,en,ar) in const [(0,3,'Study','الدراسة'),(3,5,'Practice & lab','التدريب والمختبر'),(5,8,'Diagnostics','التشخيص'),(8,12,'Account','الحساب')]) ...[
      if(!collapsed) SectionHeader(tr(context,en,ar)) else const Divider(),
      for(final d in destinations.sublist(start,end))
        if(collapsed) IconButton(isSelected:selected(d),tooltip:tr(context,d.en,d.ar),icon:Icon(d.icon),onPressed:()=>context.go(d.path))
        else ListTile(selected:selected(d),leading:Icon(d.icon),title:Text(tr(context,d.en,d.ar)),onTap:(){if(drawer) Navigator.pop(context);context.go(d.path);}),
    ],
  ]);
  Future<void> _logout() async {
    if(signingOut)return;
    signingOut=true;
    try {await ref.read(authProvider.notifier).logout();}
    on AuthFailure catch(_){if(mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(tr(context,'Could not sign out','تعذّر تسجيل الخروج'))));}
    finally{signingOut=false;}
  }
  @override
  Widget build(BuildContext context){
    final wide=MediaQuery.sizeOf(context).width>=920;
    final d=destinations.firstWhere(selected,orElse:()=>destinations.first);
    final user=ref.watch(authProvider).asData?.value?.user;
    final summary=ref.watch(summaryProvider);
    final streak=number(summary.asData?.value['streak']);
    final offline=summary.asError?.error is StudentFailure && (summary.asError!.error as StudentFailure).offline;
    return Scaffold(key:scaffold,drawer:wide?null:Drawer(child:SafeArea(child:nav(false,true))),
      appBar:AppBar(leading:IconButton(icon:const Icon(Icons.menu),tooltip:tr(context,'Navigation','التنقل'),onPressed:(){if(wide){setState(()=>compact=!compact);}else{scaffold.currentState?.openDrawer();}}),
        title:Text(tr(context,d.en,d.ar),overflow:TextOverflow.ellipsis),actions:[
          if(wide) MetricPill(tr(context,'Streak','التتابع'),streak>0?'$streak':'—',icon:Icons.local_fire_department_outlined),
          IconButton(onPressed:_palette,tooltip:tr(context,'Search (Ctrl/⌘ + K)','بحث (Ctrl/⌘ + K)'),icon:const Icon(Icons.search)),
          TextButton(onPressed:()=>ref.read(localeProvider.notifier).toggle(),child:Text(tr(context,'AR','EN'))),
          IconButton(onPressed:()=>ref.read(themeProvider.notifier).toggle(Theme.of(context).brightness),tooltip:tr(context,'Toggle theme','تبديل المظهر'),icon:const Icon(Icons.contrast)),
          PopupMenuButton<String>(icon:const CircleAvatar(radius:14,child:Icon(Icons.person,size:16)),onSelected:(value){if(value=='logout'){_logout();}else{context.go('/app/settings');}},itemBuilder:(context)=>[
            PopupMenuItem(value:'settings',child:Text(user?.name??tr(context,'Settings','الإعدادات'))),
            PopupMenuItem(value:'logout',child:Text(tr(context,'Sign out','تسجيل الخروج'))),
          ]),
        ]),
      body:ScienceBackdrop(child:Row(children:[
        if(wide) ...[AnimatedContainer(duration:forgeMotion,curve:Curves.easeOutCubic,width:compact?68:224,child:nav(compact,false)),const VerticalDivider(width:1)],
        Expanded(child:Column(children:[
          if(offline) Material(color:Theme.of(context).colorScheme.secondaryContainer,child:ListTile(dense:true,leading:const Icon(Icons.cloud_off_outlined),title:Text(tr(context,'API offline · local tools still work','الخادم غير متصل · الأدوات المحلية تعمل')),trailing:IconButton(onPressed:()=>ref.invalidate(summaryProvider),tooltip:tr(context,'Retry','إعادة المحاولة'),icon:const Icon(Icons.refresh)))),
          Expanded(child:MediaQuery(data:MediaQuery.of(context).copyWith(textScaler:TextScaler.linear(MediaQuery.textScalerOf(context).scale(1)*ref.watch(studentFontScale))),child:widget.child)),
        ])),
      ])));
  }
}
