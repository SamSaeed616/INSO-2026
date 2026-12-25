import 'package:flutter/material.dart';
import '../../core/l10n/locale.dart';
import '../../core/learning/arabic_normalizer.dart';
import '../../core/physics/units_constants.dart';
import '../student_shared/student_widgets.dart';
import 'lab_tools.dart';

class UnitsLab extends StatelessWidget {
  const UnitsLab(this.data,{super.key});
  final LabData data;
  @override
  Widget build(BuildContext context){
    final dimension=UnitDimension.values[data.range('dimension',0,0,UnitDimension.values.length-1.0).toInt()];
    final units=PhysicsUnit.values.where((u)=>u.dimension==dimension).toList();
    final from=units[data.range('from',0,0,units.length-1.0).toInt()];
    final to=units[data.range('to',1,0,units.length-1.0).toInt()];
    final input=data.read('input','1');
    final value=labNumber(input);
    final converted=value==null?null:from.convertTo(value,to);
    final query=normalizeArabicSearch(data.read('query',''));
    final constants=codataConstants.where((c)=>normalizeArabicSearch('${c.name} ${c.symbol} ${c.unit}').contains(query));
    const dims=[('Energy','الطاقة'),('Mass','الكتلة'),('Activity','النشاط'),('Absorbed dose','الجرعة الممتصة'),('Equivalent dose','الجرعة المكافئة'),('Inverse length','مقلوب الطول')];
    Widget selector(String key,PhysicsUnit active,String label)=>DropdownButtonFormField<PhysicsUnit>(key:ValueKey('$key:${active.name}'),initialValue:active,isExpanded:true,decoration:InputDecoration(labelText:label),items:[for(final u in units)DropdownMenuItem(value:u,child:Text(u.symbol))],onChanged:(v){if(v!=null)data.set(key,units.indexOf(v));});
    return LabLayout(controls:[
      SectionHeader(tr(context,'Unit converter','محوّل الوحدات')),
      DropdownButtonFormField<UnitDimension>(initialValue:dimension,isExpanded:true,decoration:InputDecoration(labelText:tr(context,'Dimension','البُعد')),items:[for(final d in UnitDimension.values)DropdownMenuItem(value:d,child:Text(tr(context,dims[d.index].$1,dims[d.index].$2)))],onChanged:(v){if(v!=null)data.load({...data.snapshot,'dimension':v.index,'from':0,'to':1});}),
      selector('from',from,tr(context,'From','من')),
      selector('to',to,tr(context,'To','إلى')),
      TextFormField(key:ValueKey('input:${data.read('swap',0)}'),initialValue:input,style:tabular,onChanged:(v)=>data.set('input',v),decoration:InputDecoration(labelText:from.symbol)),
      MetricPill(to.symbol,converted?.isFinite==true?converted!.toStringAsPrecision(10):'—'),
      OutlinedButton.icon(onPressed:()=>data.load({...data.snapshot,'from':units.indexOf(to),'to':units.indexOf(from),'input':converted?.isFinite==true?converted.toString():input,'swap':data.read('swap',0)+1}),icon:const Icon(Icons.swap_horiz),label:Text(tr(context,'Reverse conversion','اعكس التحويل'))),
    ],results:[
      SectionHeader(tr(context,'CODATA constants','ثوابت CODATA')),
      TextFormField(initialValue:data.read('query',''),onChanged:(v)=>data.set('query',v),decoration:InputDecoration(prefixIcon:const Icon(Icons.search),hintText:tr(context,'Search constants','ابحث في الثوابت'))),
      if(constants.isEmpty) EmptyScienceState(title:tr(context,'No matching constants','لا توجد ثوابت مطابقة')),
      for(final c in constants) Padding(padding:const EdgeInsetsDirectional.only(top:8),child:ForgeCard(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text(c.name),Text('${c.symbol} = ${c.value} ${c.unit}',style:tabular),
        Text(c.sigma==0?tr(context,'Exact','دقيق'):'σ = ${c.sigma} ${c.unit}',style:tabular),
        Wrap(children:[TextButton(onPressed:()=>copyText(context,'${c.symbol} = ${c.value} ${c.unit}'),child:Text(tr(context,'Copy text','نسخ النص'))),TextButton(onPressed:()=>copyText(context,_latex(c)),child:Text(tr(context,'Copy LaTeX','نسخ LaTeX')))]),
      ]))),
    ]);
  }
  String _latex(PhysicalConstant c){
    final parts=c.value.toStringAsExponential().split('e');
    final symbol=c.symbol.replaceAll('ℏ',r'\hbar').replaceAll('α',r'\alpha').replaceAll('μ',r'\mu').replaceAll('ε',r'\epsilon').replaceAll('₀','_0').replaceAll('ₑ','_e').replaceAll('ₚ','_p');
    return '$symbol = ${parts.first} \\times 10^{${int.parse(parts.last)}}\\,\\mathrm{${c.unit.replaceAll('·',r'\,').replaceAll('²','^{2}').replaceAll('⁻¹','^{-1}')}}';
  }
}
