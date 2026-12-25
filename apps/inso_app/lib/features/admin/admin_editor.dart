import 'dart:convert';
import 'package:flutter/material.dart';
import '../../core/l10n/locale.dart';
import '../../core/widgets/smart_math_text.dart';
import 'admin_api.dart';
import 'admin_workbench.dart';

enum FieldKind { text, multiline, integer, optionalInteger, boolean, json, nullable }

class AdminField {
  const AdminField(this.key, this.en, this.ar, [this.kind = FieldKind.text, this.initial]);
  final String key, en, ar;
  final FieldKind kind;
  final Object? initial;
}

Future<bool?> editAdmin(
  BuildContext context,
  String title,
  List<AdminField> fields,
  Json item,
  Future<void> Function(Json) save, {
  bool preview = false,
}) => showDialog<bool>(context: context, barrierDismissible: false, builder: (_) => _Editor(title, fields, item, save, preview));

class _Editor extends StatefulWidget {
  const _Editor(this.title, this.fields, this.item, this.save, this.preview);
  final String title;
  final List<AdminField> fields;
  final Json item;
  final Future<void> Function(Json) save;
  final bool preview;
  @override
  State<_Editor> createState() => _EditorState();
}

class _EditorState extends State<_Editor> {
  final controllers = <String, TextEditingController>{};
  final flags = <String, bool>{};
  bool busy = false;
  String? error;
  @override
  void initState() {
    super.initState();
    for (final field in widget.fields) {
      final value = widget.item.containsKey(field.key) ? widget.item[field.key] : field.initial;
      if (field.kind == FieldKind.boolean) {
        flags[field.key] = value == true;
      } else {
        controllers[field.key] = TextEditingController(text: field.kind == FieldKind.json ? pretty.convert(value) : value?.toString() ?? '');
      }
    }
  }

  @override
  void dispose() {
    for (final c in controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> save() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final data = <String, dynamic>{};
      for (final field in widget.fields) {
        final raw = controllers[field.key]?.text ?? '';
        try {
          data[field.key] = switch (field.kind) {
            FieldKind.boolean => flags[field.key],
            FieldKind.integer => int.parse(raw.trim()),
            FieldKind.optionalInteger => raw.trim().isEmpty ? null : int.parse(raw.trim()),
            FieldKind.json => jsonDecode(raw),
            FieldKind.nullable => raw.trim().isEmpty ? null : raw.trim(),
            _ => raw,
          };
        } on FormatException {
          throw FormatException(tr(context, field.en, field.ar));
        }
      }
      await widget.save(data);
      if (mounted) Navigator.pop(context, true);
    } on FormatException catch (e) {
      if (mounted) setState(() => error = '${tr(context, 'Invalid field', 'حقل غير صالح')}: ${e.message}');
    } catch (e) {
      if (mounted) setState(() => error = adminError(context, e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget preview(String lang) => Expanded(
    child: Directionality(
      textDirection: lang == 'Ar' ? TextDirection.rtl : TextDirection.ltr,
      child: Padding(
        padding: const EdgeInsetsDirectional.all(8),
        child: ValueListenableBuilder(valueListenable: controllers['body$lang']!, builder: (_, value, _) => SmartMathText(value.text)),
      ),
    ),
  );
  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: AlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        width: 760,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final f in widget.fields)
                if (f.kind == FieldKind.boolean)
                  SwitchListTile(
                    title: Text(tr(context, f.en, f.ar)),
                    value: flags[f.key]!,
                    onChanged: busy ? null : (v) => setState(() => flags[f.key] = v),
                  )
                else
                  Padding(
                    padding: const EdgeInsetsDirectional.only(bottom: 8),
                    child: TextField(
                      enabled: !busy,
                      controller: controllers[f.key],
                      maxLines: f.kind == FieldKind.json || f.kind == FieldKind.multiline ? 5 : 1,
                      textDirection: f.key.endsWith('Ar') ? TextDirection.rtl : TextDirection.ltr,
                      decoration: InputDecoration(labelText: tr(context, f.en, f.ar)),
                    ),
                  ),
              if (widget.preview) ...[
                Text(tr(context, 'English / Arabic live preview', 'معاينة مباشرة بالإنجليزية والعربية')),
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [preview('En'), preview('Ar')]),
              ],
              if (error case final message?) Text(message, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: busy ? null : () => Navigator.pop(context), child: Text(tr(context, 'Cancel', 'إلغاء'))),
        FilledButton(onPressed: busy ? null : save, child: Text(tr(context, 'Save', 'حفظ'))),
      ],
    ),
  );
}
