import 'dart:convert';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/l10n/locale.dart';
import '../dashboard/dashboard_page.dart';
import '../student_shared/student_api.dart';
import '../student_shared/student_widgets.dart';
import '../virtual_lab/lab_tools.dart';

final _sources=FutureProvider.autoDispose((ref)async{
  final api=ref.watch(studentApiProvider);
  return (lessons:await api.lessons({'limit':100}),problems:await api.problems({'limit':100}),mistakes:await api.mistakes());
});
class AnalyticsPage extends ConsumerWidget{
  const AnalyticsPage({super.key});
  @override
  Widget build(BuildContext context,WidgetRef ref)=>StudentPage(route:'/app/analytics',title:tr(context,'Learning analytics','تحليلات التعلّم'),children:[
    AsyncStateView(value:ref.watch(activityProvider),retry:()=>ref.invalidate(activityProvider),data:(export){
      final days=<String,double>{};
      final today=DateUtils.dateOnly(DateTime.now());
      String day(DateTime t)=>t.toIso8601String().split('T').first;
      for(var i=6;i>=0;i--){days[day(DateTime(today.year,today.month,today.day-i))]=0;}
      var observed=false;
      for(final row in rows(export['events'])){
        final date=DateTime.tryParse(text(row,'createdAt'))?.toLocal();
        if(date==null)continue;
        final key=day(date);
        if(days.containsKey(key)){days[key]=days[key]!+number(row['minutes']);observed=true;}
      }
      return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        Wrap(spacing:8,children:[OutlinedButton(onPressed:()=>copyText(context,const JsonEncoder.withIndent('  ').convert(export)),child:Text(tr(context,'Copy JSON','نسخ JSON'))),OutlinedButton(onPressed:()=>copyText(context,_attemptCsv(rows(export['attempts']))),child:Text(tr(context,'Copy attempts CSV','نسخ المحاولات CSV')))]),
        SectionHeader(tr(context,'Study minutes · last 7 days','دقائق الدراسة · آخر ٧ أيام')),
        if(observed) ForgeCard(child:Column(children:[
          Directionality(textDirection:TextDirection.ltr,child:SizedBox(height:165,child:LineChart(duration:Duration.zero,LineChartData(minY:0,maxY:days.values.every((v)=>v==0)?1:null,titlesData:const FlTitlesData(show:false),borderData:FlBorderData(show:false),lineBarsData:[LineChartBarData(color:plotInk(context),barWidth:2,belowBarData:BarAreaData(show:true,color:plotInk(context).withValues(alpha:.16)),spots:[for(final (i,v) in days.values.indexed)FlSpot(i.toDouble(),v)])])))),
          LabTable([tr(context,'Date','التاريخ'),tr(context,'Minutes','الدقائق')],[for(final e in days.entries)[e.key,fmt(e.value)]]),
        ]))else EmptyScienceState(title:tr(context,'No study events this week','لا توجد أحداث دراسة هذا الأسبوع')),
        AsyncStateView(value:ref.watch(_sources),retry:()=>ref.invalidate(_sources),data:(sources)=>_derived(context,export,sources.lessons,sources.problems,sources.mistakes)),
      ]);
    }),
  ]);
  Widget _derived(BuildContext context,Json export,List<Json> lessons,List<Json> problems,List<Json> mistakes){
    final topics=<String,List<num>>{};
    final lessonTopics={for(final l in lessons)l['id']:text(l,'topicSlug')};
    for(final row in rows(export['progress'])){
      final topic=lessonTopics[row['lessonId']];if(topic!=null)(topics[topic]??=[]).add(number(row['progress']));
    }
    final tags=<String,int>{};
    for(final row in mistakes){final list=object(row['mistake'])['errorTags'];if(list is List){for(final tag in list.whereType<String>()){tags.update(tag,(n)=>n+1,ifAbsent:()=>1);}}}
    final levels={for(final p in problems)p['id']:number(p['difficulty']).toDouble()};
    final attempts=[for(final a in rows(export['attempts'])) if(levels.containsKey(a['problemId'])&&number(a['maxScore'])>0)FlSpot(levels[a['problemId']]!,100*number(a['selfScore'])/number(a['maxScore']))];
    return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      SectionHeader(tr(context,'Tracked lesson progress by topic','تقدّم الدروس حسب الموضوع'),subtitle:tr(context,'Mean progress across lessons with a progress record','متوسط تقدم الدروس ذات السجل')),
      if(topics.isEmpty) EmptyScienceState(title:tr(context,'No tracked lessons','لا توجد دروس متتبعة')) else ForgeCard(child:Column(children:[for(final e in topics.entries)_bar(context,e.key,e.value.fold<num>(0,(a,b)=>a+b)/e.value.length)])),
      SectionHeader(tr(context,'Mistake tags','وسوم الأخطاء')),
      if(tags.isEmpty) EmptyScienceState(title:tr(context,'No tagged mistakes','لا توجد أخطاء موسومة')) else ForgeCard(child:Column(children:[for(final e in tags.entries)_bar(context,e.key,100*e.value/tags.values.fold<int>(0,(a,b)=>a+b),label:'${e.value}')])),
      if(attempts.isEmpty) ...[SectionHeader(tr(context,'Score by difficulty','النتيجة حسب الصعوبة')),EmptyScienceState(title:tr(context,'No scored attempts with difficulty data','لا توجد محاولات مصححة مع بيانات الصعوبة'))] else ForgeCard(child:Column(children:[
        LabPlot(label:tr(context,'Self-assessed score by difficulty','التقييم الذاتي حسب الصعوبة'),xLabel:tr(context,'Difficulty','الصعوبة'),yLabel:'%',samples:attempts),
        LabTable([tr(context,'Difficulty','الصعوبة'),'%'],[for(final point in attempts)[fmt(point.x),fmt(point.y)]]),
      ])),
    ]);
  }
  Widget _bar(BuildContext context,String title,double percent,{String? label})=>ListTile(title:Text(title),subtitle:LinearProgressIndicator(value:(percent/100).clamp(0,1)),trailing:Text(label??'${percent.toStringAsFixed(1)}%',style:tabular));
  String _attemptCsv(List<Json> attempts){
    const cols=['problemId','createdAt','hintsUsed','selfScore','maxScore'];
    return [cols.join(','),for(final row in attempts)cols.map((c)=>'"${text(row,c).replaceAll('"','""')}"').join(',')].join('\n');
  }
}
