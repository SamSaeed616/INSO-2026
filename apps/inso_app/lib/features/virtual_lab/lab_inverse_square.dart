import 'dart:math' as m;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../../core/l10n/locale.dart';
import '../../core/physics/attenuation_engine.dart';
import '../../core/physics/inverse_square_engine.dart';
import '../student_shared/student_widgets.dart';
import 'lab_tools.dart';
import 'lab_verify_box.dart';

class InverseSquareLab extends StatelessWidget {
  const InverseSquareLab(this.data,{super.key});
  final LabData data;
  @override
  Widget build(BuildContext context){
    final near=data.range('near',.5,.25,3);
    final far=data.range('far',4,near+.25,12);
    final angle=data.range('angle',30,1,90);
    final detector=data.range('detector',10,0,90);
    final trans=data.range('transmission',.8,0,1);
    final bg=data.range('background',5,0,50);
    final linear=data.read('linear',false);
    final seed=data.range('seed',1,0,2147483647).toInt();
    final random=PoissonSampler(seed);
    final col=Collimator(halfAngleRadians:angle*m.pi/180,transmission:trans);
    final radians=detector*m.pi/180;
    const strength=100.0, seconds=5.0;
    double model(double d)=>inverseSquareIntensity(distance:d,strength:strength,background:bg,collimator:col,angleRadians:radians);
    double x(double d)=>linear?1/(d*d):d;
    final readings=<InverseSquareReading>[
      for(var i=0;i<12;i++) (() {
        final d=near+(far-near)*i/11;
        final counts=random.sample(model(d)*seconds);
        return (distance:d,intensity:counts/seconds,sigma:m.sqrt(m.max(1,counts))/seconds,angleRadians:radians);
      })(),
    ];
    final fit=fitInverseSquare(readings,collimator:col);
    final xLabel=linear?'1/d² (m⁻²)':'d (m)';
    return LabLayout(controls:[
      SectionHeader(tr(context,'Geometry & background','الهندسة والخلفية'),subtitle:'A = 100 cps·m²'),
      LabNumber(tr(context,'Near distance (m)','المسافة القريبة (م)'),near,.25,3,(v)=>data.set('near',v)),
      LabNumber(tr(context,'Far distance (m)','المسافة البعيدة (م)'),far,near+.25,12,(v)=>data.set('far',v)),
      LabNumber(tr(context,'Collimator half-angle (°)','نصف زاوية الموازاة (°)'),angle,1,90,(v)=>data.set('angle',v)),
      LabNumber(tr(context,'Detector angle (°)','زاوية الكاشف (°)'),detector,0,90,(v)=>data.set('detector',v)),
      LabNumber(tr(context,'Transmission','النفاذية'),trans,0,1,(v)=>data.set('transmission',v)),
      LabNumber(tr(context,'Background (cps)','الخلفية (عدّة/ث)'),bg,0,50,(v)=>data.set('background',v)),
      SwitchListTile(contentPadding:EdgeInsetsDirectional.zero,title:const Text('I vs 1/d²'),value:linear,onChanged:(v)=>data.set('linear',v)),
      OutlinedButton(onPressed:()=>data.set('seed',(seed+1)%2147483647),child:Text(tr(context,'Resample counts','أعد أخذ العينات'))),
      LabVerifyBox(prompt:tr(context,'Calculate the predicted rate at the near distance.','احسب المعدل المتوقع عند المسافة القريبة.'),expected:model(near),unit:'cps'),
    ],results:[
      LabPlot(label:tr(context,'Simulated detector rate','محاكاة معدل الكاشف'),xLabel:xLabel,yLabel:'I (cps)',samples:[for(final r in readings) FlSpot(x(r.distance),r.intensity)],errors:[for(final r in readings)r.sigma],model:[for(var i=0;i<=40;i++) FlSpot(x(near+(far-near)*i/40),model(near+(far-near)*i/40))]),
      if(fit==null) EmptyScienceState(title:tr(context,'No fit: the beam does not reach the detector','لا توجد ملاءمة: الحزمة لا تصل للكاشف')) else ...[
        Wrap(spacing:8,children:[MetricPill('A ± σ (cps·m²)','${fmt(fit.slope)} ± ${fmt(fit.sigmaSlope)}'),MetricPill('B (cps)',fmt(fit.intercept)),MetricPill('R²',fmt(fit.rSquared)),MetricPill('χ²ᵣ',fmt(fit.reducedChiSquared))]),
        LabPlot(label:tr(context,'Residuals','البواقي'),xLabel:xLabel,yLabel:'ΔI (cps)',samples:[for(var i=0;i<readings.length;i++)FlSpot(x(readings[i].distance),fit.residuals[i])]),
      ],
      LabTable(const ['d (m)','I (cps)','σ (cps)'],[for(final r in readings)[fmt(r.distance),fmt(r.intensity),fmt(r.sigma)]]),
    ]);
  }
}
