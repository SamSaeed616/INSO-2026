import 'dart:math' as m;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../../core/l10n/locale.dart';
import '../../core/physics/attenuation_engine.dart';
import '../../core/physics/half_life_engine.dart';
import '../student_shared/student_widgets.dart';
import 'lab_tools.dart';
import 'lab_verify_box.dart';

class HalfLifeLab extends StatelessWidget {
  const HalfLifeLab(this.data,{super.key});
  final LabData data;
  @override
  Widget build(BuildContext context){
    final preset=data.range('preset',0,0,4).toInt();
    final half=preset==4?data.range('half',100,1,1e12):HalfLifePreset.values[preset].seconds;
    final n0=data.range('n0',1500,10,10000);
    final bins=data.range('bins',16,6,36).round();
    final duration=half*4/bins;
    final bgCounts=data.range('background',2,0,100);
    final bg=bgCounts/duration;
    final seed=data.range('seed',1,0,2147483647).toInt();
    final linear=data.read('linear',false);
    final random=PoissonSampler(seed);
    final engine=HalfLifeEngine(n0:n0,halfLife:half,backgroundRate:bg);
    final readings=[for(var i=0;i<bins;i++)engine.sampleBin(i*duration,duration,random)];
    final fit=fitHalfLife(readings,backgroundRate:bg);
    final visible=readings.where((r)=>!linear||r.counts>bgCounts);
    return LabLayout(controls:[
      SectionHeader(tr(context,'Isotope & acquisition','النظير وجمع البيانات')),
      Wrap(spacing:6,children:[for(var i=0;i<5;i++)ChoiceChip(selected:i==preset,label:Text(['F-18','I-131','Co-60','C-14',tr(context,'Custom','مخصص')][i]),onSelected:(_)=>data.set('preset',i))]),
      if(preset==4) TextFormField(key:ValueKey(half),initialValue:fmt(half),style:tabular,decoration:const InputDecoration(labelText:'T₁/₂ (s)'),onFieldSubmitted:(s){final v=labNumber(s);if(v!=null)data.set('half',v.clamp(1,1e12));}),
      MetricPill('T₁/₂ (s)',fmt(half)),
      LabNumber('N₀',n0,10,10000,(v)=>data.set('n0',v)),
      LabNumber(tr(context,'Time bins','الفواصل الزمنية'),bins.toDouble(),6,36,(v)=>data.set('bins',v.round())),
      LabNumber(tr(context,'Background counts / bin','عدّات الخلفية لكل فاصل'),bgCounts,0,100,(v)=>data.set('background',v)),
      SwitchListTile(contentPadding:EdgeInsetsDirectional.zero,title:const Text('ln(A − B)'),value:linear,onChanged:(v)=>data.set('linear',v)),
      OutlinedButton(onPressed:()=>data.set('seed',(seed+1)%2147483647),child:Text(tr(context,'Resample time bins','أعد أخذ عينات الفواصل'))),
      LabVerifyBox(prompt:tr(context,'How many nuclei remain after two half-lives?','كم نواة تبقى بعد عمرَي نصف؟'),expected:engine.remaining(2*half),unit:''),
    ],results:[
      LabPlot(label:tr(context,'Simulated decay','محاكاة الاضمحلال'),xLabel:'t (s)',yLabel:linear?'ln(A − B)':'N',bars:!linear,samples:[for(final r in visible) FlSpot(r.start,linear?m.log(r.counts/duration-bg):r.counts.toDouble())]),
      Wrap(spacing:8,children:[MetricPill('T₁/₂ ± σ (s)','${fmt(fit?.halfLife)} ± ${fmt(fit?.sigmaHalfLife)}'),MetricPill('R²',fmt(fit?.logFit.rSquared)),MetricPill('χ²ᵣ',fmt(fit?.logFit.reducedChiSquared))]),
      if(fit!=null) LabPlot(label:tr(context,'Residuals','البواقي'),xLabel:'t (s)',yLabel:'Δ ln(A − B)',samples:[for(final r in readings)if(r.counts>bgCounts)FlSpot(r.start,m.log(r.counts/duration-bg)-fit.logFit.intercept-fit.logFit.slope*r.start)]),
      LabTable(const ['t (s)','Δt (s)','N'],[for(final r in readings)[fmt(r.start),fmt(r.duration),'${r.counts}']]),
    ]);
  }
}
