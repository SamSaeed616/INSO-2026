import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../../core/l10n/locale.dart';
import '../../core/physics/uncertainty_parser.dart';
import '../student_shared/student_widgets.dart';
import 'lab_tools.dart';

class UncertaintyLab extends StatelessWidget {
  const UncertaintyLab(this.data,{super.key});
  final LabData data;
  @override
  Widget build(BuildContext context){
    final source=data.read('expression','');
    UncertaintyExpression? expression;
    PropagatedUncertainty? propagated;
    String? error;
    try {
      if(source.trim().isNotEmpty){
        expression=UncertaintyExpression.parse(source);
        final measurements=<String,Measurement>{};
        for(final name in expression.variables){
          final value=labNumber(data.read('value:$name',''));
          final sigma=labNumber(data.read('sigma:$name',''));
          if(value==null||sigma==null||sigma<0)continue;
          measurements[name]=(value:value,sigma:sigma);
        }
        if(measurements.length==expression.variables.length) propagated=expression.propagate(measurements);
      }
    } on FormatException catch(e){error=e.message;} on ArgumentError catch(e){error='${e.message}';} on StateError catch(e){error=e.message;}
    final result=propagated;
    return LabLayout(controls:[
      SectionHeader(tr(context,'Measurement model','نموذج القياس')),
      TextFormField(initialValue:source,onChanged:(v)=>data.set('expression',v),decoration:InputDecoration(labelText:tr(context,'Expression','التعبير'),hintText:'x / sqrt(y)')),
      for(final name in expression?.variables??const <String>{}) Padding(key:ValueKey(name),padding:const EdgeInsetsDirectional.only(top:12),child:Row(children:[
        Expanded(child:TextFormField(initialValue:data.read('value:$name',''),style:tabular,onChanged:(v)=>data.set('value:$name',v),decoration:InputDecoration(labelText:name))),
        const Padding(padding:EdgeInsetsDirectional.symmetric(horizontal:8),child:Text('±')),
        Expanded(child:TextFormField(initialValue:data.read('sigma:$name',''),style:tabular,onChanged:(v)=>data.set('sigma:$name',v),decoration:InputDecoration(labelText:'σ($name)'))),
      ])),
    ],results:[
      if(error!=null) EmptyScienceState(title:tr(context,'Check the expression','تحقق من التعبير'),detail:error)
      else if(result==null) EmptyScienceState(title:tr(context,'Enter an expression and measurements','أدخل تعبيرًا وقياسات'),detail:tr(context,'Each uncertainty must be nonnegative.','يجب ألا يكون عدم اليقين سالبًا.'))
      else ...[
        MetricPill(tr(context,'Propagated result','النتيجة بعد الانتشار'),_rounded(roundUncertainty((value:result.value,sigma:result.sigma)))),
        if(result.contributionsPercent.isNotEmpty) ...[
          SectionHeader(tr(context,'Contribution to variance','المساهمة في التباين')),
          for(final entry in result.contributionsPercent.entries)
            Padding(padding:const EdgeInsetsDirectional.only(bottom:6),child:Row(children:[
              SizedBox(width:72,child:Text(entry.key,overflow:TextOverflow.ellipsis)),
              Expanded(child:Directionality(textDirection:TextDirection.ltr,child:SizedBox(height:26,child:BarChart(duration:Duration.zero,BarChartData(rotationQuarterTurns:1,minY:0,maxY:100,gridData:const FlGridData(show:false),titlesData:const FlTitlesData(show:false),borderData:FlBorderData(show:false),barGroups:[BarChartGroupData(x:0,barRods:[BarChartRodData(toY:entry.value,color:plotInk(context),width:10)])]))))),
              SizedBox(width:70,child:Text('${entry.value.toStringAsFixed(1)}%',style:tabular,textAlign:TextAlign.end)),
            ])),
        ],
      ],
    ]);
  }
  String _rounded(Measurement r){
    if(r.sigma==0)return '${fmt(r.value)} ± 0';
    final exponent=int.parse(r.sigma.toStringAsExponential().split('e').last);
    final sig=r.sigma/double.parse('1e$exponent')<3?2:1;
    final places=sig-1-exponent;
    if(places<0||places>12)return '${r.value} ± ${r.sigma.toStringAsPrecision(sig)}';
    return '${r.value.toStringAsFixed(places)} ± ${r.sigma.toStringAsFixed(places)}';
  }
}
