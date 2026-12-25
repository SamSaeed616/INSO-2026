import 'dart:math' as m;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../../core/l10n/locale.dart';
import '../../core/physics/attenuation_engine.dart';
import '../../core/physics/regression_engine.dart';
import '../student_shared/student_widgets.dart';
import 'lab_tools.dart';
import 'lab_verify_box.dart';

class AttenuationLab extends StatelessWidget {
  const AttenuationLab(this.data,{super.key});
  final LabData data;
  @override
  Widget build(BuildContext context){
    final absorber=Absorber.values[data.range('absorber',0,0,3).toInt()];
    final thickness=data.range('thickness',3,.1,25);
    final beam=data.range('beam',300,10,1000);
    final linear=data.read('linear',false);
    final seed=data.range('seed',1,0,2147483647).toInt();
    final random=PoissonSampler(seed);
    const seconds=10.0;
    double model(double x)=>attenuatedRate(x,mu:absorber.mu,i0:beam);
    final readings=<AttenuationReading>[
      for(var i=0;i<12;i++) (thickness:thickness*i/11,counts:random.sample(model(thickness*i/11)*seconds).toDouble(),seconds:seconds),
    ];
    final fit=fitAttenuation(readings);
    final logFit=weightedRegression([for(final r in readings) if(r.counts>0) (x:r.thickness,y:m.log(r.counts/seconds),sigma:1/m.sqrt(r.counts))]);
    final visible=readings.where((r)=>!linear||r.counts>0).toList();
    return LabLayout(controls:[
      SectionHeader(tr(context,'Absorber','المادة الماصّة')),
      Wrap(spacing:6,children:[for(final a in Absorber.values) ChoiceChip(label:Text(tr(context,['Lead','Aluminum','Concrete','Water'][a.index],['رصاص','ألمنيوم','خرسانة','ماء'][a.index])),selected:a==absorber,onSelected:(_)=>data.set('absorber',a.index))]),
      LabNumber(tr(context,'Maximum thickness (cm)','أقصى سُمك (سم)'),thickness,.1,25,(v)=>data.set('thickness',v)),
      LabNumber(tr(context,'Incident rate (cps)','المعدل الساقط (عدّة/ث)'),beam,10,1000,(v)=>data.set('beam',v)),
      SwitchListTile(contentPadding:EdgeInsetsDirectional.zero,title:const Text('ln(I)'),value:linear,onChanged:(v)=>data.set('linear',v)),
      OutlinedButton(onPressed:()=>data.set('seed',(seed+1)%2147483647),child:Text(tr(context,'Resample Poisson counts','أعد أخذ عينات بواسون'))),
      LabVerifyBox(prompt:tr(context,'Calculate the model half-value layer in cm.','احسب سُمك نصف القيمة بالسنتيمتر.'),expected:absorber.hvl,unit:'cm'),
    ],results:[
      LabPlot(label:tr(context,'Simulated gamma attenuation','محاكاة توهين غاما'),xLabel:'x (cm)',yLabel:linear?'ln(I)':'I (cps)',samples:[for(final r in visible) FlSpot(r.thickness,linear?m.log(r.counts/seconds):r.counts/seconds)],errors:[for(final r in visible) linear?1/m.sqrt(r.counts):m.sqrt(r.counts)/seconds],model:[for(var i=0;i<=48;i++) FlSpot(thickness*i/48,linear?m.log(model(thickness*i/48)):model(thickness*i/48))]),
      Wrap(spacing:8,children:[MetricPill('μ ± σ (cm⁻¹)','${fmt(fit?.mu)} ± ${fmt(fit?.sigmaMu)}'),MetricPill('HVL (cm)',fmt(fit?.hvl)),MetricPill('R²',fmt(fit?.rSquared)),MetricPill('χ²ᵣ',fmt(logFit?.reducedChiSquared))]),
      if(logFit!=null) LabPlot(label:tr(context,'Log-fit residuals','بواقي الملاءمة اللوغاريتمية'),xLabel:'x (cm)',yLabel:'Δ ln(I)',samples:[for(final r in readings) if(r.counts>0) FlSpot(r.thickness,m.log(r.counts/seconds)-logFit.intercept-logFit.slope*r.thickness)]),
      LabTable(const ['x (cm)','N','t (s)','I (cps)'],[for(final r in readings) [fmt(r.thickness),'${r.counts.toInt()}','$seconds',fmt(r.counts/seconds)]]),
    ]);
  }
}
