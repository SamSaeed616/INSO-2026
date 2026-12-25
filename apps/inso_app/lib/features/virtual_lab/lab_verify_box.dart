import 'package:flutter/material.dart';
import '../../core/l10n/locale.dart';
import '../../core/learning/answer_grader.dart';
import '../student_shared/student_widgets.dart';
import 'lab_tools.dart';

class LabVerifyBox extends StatefulWidget {
  const LabVerifyBox({super.key,required this.prompt,required this.expected,required this.unit});
  final String prompt,unit;
  final double expected;
  @override
  State<LabVerifyBox> createState()=>_LabVerifyBoxState();
}
class _LabVerifyBoxState extends State<LabVerifyBox>{
  String answer='',unit='';
  @override
  Widget build(BuildContext context){
    final value=labNumber(answer);
    final grade=value==null?null:gradeNumericAnswer(answer:answer,expected:widget.expected,tolerancePercent:5,unit:unit,expectedUnit:widget.unit,significantFigures:3);
    return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      SectionHeader(tr(context,'Student verification','التحقق الذاتي'),subtitle:widget.prompt),
      Wrap(spacing:12,runSpacing:8,children:[
        SizedBox(width:134,child:TextField(style:tabular,decoration:InputDecoration(labelText:tr(context,'Value','القيمة')),onChanged:(s)=>setState(()=>answer=s))),
        SizedBox(width:106,child:TextField(decoration:InputDecoration(labelText:tr(context,'Unit','الوحدة')),onChanged:(s)=>setState(()=>unit=s))),
      ]),
      if(grade!=null&&value!=null) Wrap(spacing:8,children:[
        MetricPill(tr(context,'Error','الخطأ'),widget.expected==0?fmt(value.abs()):'${fmt((value-widget.expected).abs()/widget.expected.abs()*100)}%'),
        MetricPill(tr(context,'Tolerance','السماحية'),grade.numericMatch?tr(context,'Within 5%','ضمن ٥٪'):tr(context,'Outside 5%','خارج ٥٪'),icon:grade.numericMatch?Icons.check:Icons.error_outline),
        if(grade.unitWarning) Chip(label:Text(tr(context,'Check the unit','تحقق من الوحدة'))),
        if(grade.sigFigWarning) Chip(label:Text(tr(context,'Use 3 significant figures','استخدم ٣ أرقام معنوية'))),
      ]),
    ]);
  }
}
