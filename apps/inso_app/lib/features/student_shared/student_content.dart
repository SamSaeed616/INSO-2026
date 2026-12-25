import 'package:flutter/material.dart';
import '../../core/l10n/locale.dart';
import '../../core/learning/arabic_normalizer.dart';
import 'student_api.dart';
import 'student_widgets.dart';

String localized(BuildContext context,Json row,String field){
  final en=text(row,'${field}En'),ar=text(row,'${field}Ar');
  return tr(context,en.isEmpty?ar:en,ar.isEmpty?en:ar);
}
String contentText(BuildContext context,Object? value){
  if(value is String)return value;
  final row=object(value);
  final en=text(row,'en'),ar=text(row,'ar');
  return tr(context,en.isEmpty?ar:en,ar.isEmpty?en:ar);
}
String numericText(String source)=>normalizeArabicDigits(source).trim().replaceAll('٫','.').replaceAll('−','-');
bool validNumeric(String value)=>value.isEmpty||(value.length<=64&&RegExp(r'^[+-]?(?:\d+(?:\.\d*)?|\.\d+)(?:e[+-]?\d+)?$',caseSensitive:false).hasMatch(value)&&double.tryParse(value)?.isFinite==true);
void notice(BuildContext context,String message)=>ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(message)));
Future<void> studentAction(BuildContext context,Future<void> Function() action) async {
  try{await action();}catch(e){if(context.mounted)notice(context,studentError(context,e));}
}
Future<bool> confirmStudent(BuildContext context,String title,{String? content,String? action}) async => await showDialog<bool>(context:context,builder:(c)=>AlertDialog(title:Text(title),content:content==null?null:Text(content),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:Text(tr(c,'Cancel','إلغاء'))),FilledButton(onPressed:()=>Navigator.pop(c,true),child:Text(action??tr(c,'Continue','متابعة')))]))??false;
Future<String?> studentInput(BuildContext context,String title,{String initial='',int maxLength=200,bool password=false,int lines=1}){
  var value=initial;
  return showDialog<String>(context:context,builder:(c)=>AlertDialog(title:Text(title),content:TextFormField(initialValue:initial,autofocus:true,maxLines:lines,maxLength:maxLength,obscureText:password,onChanged:(v)=>value=v,onFieldSubmitted:(_)=>Navigator.pop(c,password?value:value.trim())),actions:[TextButton(onPressed:()=>Navigator.pop(c),child:Text(tr(c,'Cancel','إلغاء'))),FilledButton(onPressed:()=>Navigator.pop(c,password?value:value.trim()),child:Text(tr(c,'Continue','متابعة')))]));
}
