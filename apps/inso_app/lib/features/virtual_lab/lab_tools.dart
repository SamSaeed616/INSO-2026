import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/l10n/locale.dart';
import '../../core/learning/arabic_normalizer.dart';
import '../student_shared/student_api.dart';
import '../student_shared/student_widgets.dart';

class LabData extends ChangeNotifier {
  Json _values = {};
  Json get snapshot => Map.of(_values);
  void set(String key,Object value){_values[key]=value;notifyListeners();}
  void load(Json values){_values=Map.of(values);notifyListeners();}
  T read<T>(String key,T fallback)=>_values[key] is T?_values[key] as T:fallback;
  double range(String key,double fallback,double min,double max){
    final value=read<num>(key,fallback).toDouble();
    return value.isFinite?value.clamp(min,max).toDouble():fallback;
  }
}

double? labNumber(String value){
  final parsed=double.tryParse(normalizeArabicDigits(value).trim());
  return parsed?.isFinite==true?parsed:null;
}
String fmt(double? v)=>v==null||!v.isFinite?'—':v.toStringAsPrecision(4);
Color plotInk(BuildContext context)=>Theme.of(context).brightness==Brightness.dark?const Color(0xff6699f6):const Color(0xff2357c9);

class LabNumber extends StatelessWidget {
  const LabNumber(this.label,this.value,this.min,this.max,this.onChanged,{super.key});
  final String label;
  final double value,min,max;
  final ValueChanged<double> onChanged;
  @override
  Widget build(BuildContext context)=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Text('$label · ${fmt(value)}',style:tabular),
    Slider(min:min,max:max,value:value,onChanged:onChanged,semanticFormatterCallback:fmt),
    TextFormField(key:ValueKey(value),initialValue:fmt(value),keyboardType:const TextInputType.numberWithOptions(decimal:true,signed:true),style:tabular,decoration:InputDecoration(isDense:true,labelText:label),onFieldSubmitted:(s){final v=labNumber(s);if(v!=null)onChanged(v.clamp(min,max).toDouble());}),
    const SizedBox(height:12),
  ]);
}

class LabLayout extends StatelessWidget {
  const LabLayout({super.key,required this.controls,required this.results});
  final List<Widget> controls,results;
  @override
  Widget build(BuildContext context){
    final left=ForgeCard(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:controls));
    final right=ForgeCard(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:results));
    return LayoutBuilder(builder:(context,c)=>c.maxWidth>=780?Row(crossAxisAlignment:CrossAxisAlignment.start,children:[Flexible(flex:2,child:left),const SizedBox(width:12),Flexible(flex:3,child:right)]):Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[left,const SizedBox(height:12),right]));
  }
}

class LabPlot extends StatelessWidget {
  const LabPlot({super.key,required this.label,required this.xLabel,required this.yLabel,required this.samples,this.model=const [],this.errors=const [],this.bars=false});
  final String label,xLabel,yLabel;
  final List<FlSpot> samples,model;
  final List<double> errors;
  final bool bars;
  @override
  Widget build(BuildContext context){
    if(samples.isEmpty&&model.isEmpty)return EmptyScienceState(title:tr(context,'No plottable points','لا توجد نقاط قابلة للرسم'));
    final ink=plotInk(context);
    final muted=Theme.of(context).colorScheme.onSurfaceVariant;
    AxisTitles axis(double width)=>AxisTitles(sideTitles:SideTitles(showTitles:true,reservedSize:width,getTitlesWidget:(v,m)=>Text(v.abs()>=10000?v.toStringAsExponential(1):v.toStringAsPrecision(2),style:tabular.copyWith(fontSize:10))));
    final grid=FlGridData(drawVerticalLine:false,getDrawingHorizontalLine:(_)=>FlLine(color:muted.withValues(alpha:.2),strokeWidth:1));
    return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      SectionHeader(label,subtitle:'$yLabel / $xLabel'),
      if(model.isNotEmpty) Text(tr(context,'Line: model · dots: readings · whiskers: ±1σ','الخط: النموذج · النقاط: القراءات · الأشرطة: ±1σ')),
      Directionality(textDirection:TextDirection.ltr,child:SizedBox(height:220,child:bars
        ? BarChart(BarChartData(gridData:grid,borderData:FlBorderData(show:false),titlesData:FlTitlesData(leftTitles:axis(48),bottomTitles:const AxisTitles(),topTitles:const AxisTitles(),rightTitles:const AxisTitles()),barGroups:[for(var i=0;i<samples.length;i++)BarChartGroupData(x:i,barRods:[BarChartRodData(toY:samples[i].y,color:ink,width:10)])],barTouchData:BarTouchData(touchTooltipData:BarTouchTooltipData(getTooltipItem:(g,_,r,_)=>BarTooltipItem('${fmt(samples[g.x].x)} $xLabel\n${fmt(r.toY)} $yLabel',tabular.copyWith(color:Colors.white))))))
        : LineChart(LineChartData(gridData:grid,borderData:FlBorderData(show:false),titlesData:FlTitlesData(leftTitles:axis(48),bottomTitles:axis(24),topTitles:const AxisTitles(),rightTitles:const AxisTitles()),lineTouchData:LineTouchData(touchTooltipData:LineTouchTooltipData(getTooltipItems:(spots)=>[for(final point in spots) point.barIndex<(model.isEmpty?1:2)?LineTooltipItem('${fmt(point.x)}, ${fmt(point.y)}',tabular.copyWith(color:Colors.white)):null])),lineBarsData:[
          if(model.isNotEmpty) LineChartBarData(spots:model,color:ink,barWidth:2,dotData:const FlDotData(show:false)),
          LineChartBarData(spots:samples,color:muted,barWidth:0,dotData:FlDotData(getDotPainter:(_,_,_,_)=>FlDotCirclePainter(radius:4,color:muted,strokeWidth:1,strokeColor:Theme.of(context).colorScheme.surface))),
          for(var i=0;i<errors.length&&i<samples.length;i++) LineChartBarData(spots:[FlSpot(samples[i].x,samples[i].y-errors[i]),FlSpot(samples[i].x,samples[i].y+errors[i])],color:muted.withValues(alpha:.6),barWidth:1,dotData:const FlDotData(show:false)),
        ])))),
    ]);
  }
}

class LabTable extends StatelessWidget {
  const LabTable(this.headers,this.data,{super.key});
  final List<String> headers;
  final List<List<String>> data;
  @override
  Widget build(BuildContext context)=>ExpansionTile(title:Text(tr(context,'Data table','جدول البيانات')),children:[
    Align(alignment:AlignmentDirectional.centerEnd,child:TextButton.icon(onPressed:()=>copyText(context,[headers,...data].map((r)=>r.map((v)=>'"${v.replaceAll('"','""')}"').join(',')).join('\n')),icon:const Icon(Icons.copy),label:Text(tr(context,'Copy CSV','نسخ CSV')))),
    SingleChildScrollView(scrollDirection:Axis.horizontal,child:DataTable(columns:[for(final h in headers)DataColumn(label:Text(h))],rows:[for(final row in data)DataRow(cells:[for(final item in row)DataCell(Text(item,style:tabular))])])),
  ]);
}

Future<void> copyText(BuildContext context,String value) async {
  try {await Clipboard.setData(ClipboardData(text:value));if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(tr(context,'Copied','تم النسخ'))));}
  catch(_){if(context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(tr(context,'Clipboard unavailable','الحافظة غير متاحة'))));}
}
