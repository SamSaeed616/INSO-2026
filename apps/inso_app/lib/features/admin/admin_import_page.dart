import 'dart:convert';
import 'dart:typed_data';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/l10n/locale.dart';
import '../auth/auth_controller.dart';
import '../student_shared/student_widgets.dart';
import 'admin_api.dart';
import 'admin_workbench.dart';

class AdminImportPage extends ConsumerStatefulWidget {
  const AdminImportPage({super.key});
  @override
  ConsumerState<AdminImportPage> createState() => _AdminImportPageState();
}

class _AdminImportPageState extends ConsumerState<AdminImportPage> {
  final paste = TextEditingController();
  XFile? file;
  bool markdown = false, dryRun = true, publish = false, busy = false;
  Json? report;
  final history = listAdmin((AdminResource.runs, '', '', 0));
  @override
  void dispose() {
    paste.dispose();
    super.dispose();
  }

  Future<void> run() async {
    final chosen = file;
    final name = chosen?.name ?? (markdown ? 'pack.md' : 'pack.json');
    if (!dryRun && !name.toLowerCase().endsWith('.zip')) return;
    if (!dryRun && !await confirmAdmin(context, 'Apply this pack to the database?', 'تطبيق هذه الحزمة على قاعدة البيانات؟')) return;
    if (!mounted || busy) return;
    setState(() {
      busy = true;
      report = null;
    });
    try {
      const limit = 50 * 1024 * 1024;
      if (chosen != null && await chosen.length() >= limit) throw const FormatException('PACK_TOO_LARGE');
      final bytes = chosen == null ? Uint8List.fromList(utf8.encode(paste.text)) : await chosen.readAsBytes();
      if (bytes.isEmpty || bytes.length >= limit) throw const FormatException('INVALID_PACK_SIZE');
      if (!mounted) return;
      final result = await ref.read(adminApiProvider).uploadPack(name, bytes, dryRun: dryRun, publish: !dryRun && publish);
      if (mounted) {
        setState(() => report = result);
        ref.invalidate(history);
      }
    } catch (e) {
      if (mounted) showAdminError(context, e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final role = ref.watch(authProvider).asData?.value?.role;
    final zip = file?.name.toLowerCase().endsWith('.zip') ?? false;
    return ListView(
      padding: const EdgeInsetsDirectional.all(20),
      children: [
        SectionHeader(
          tr(context, 'Content pack uploader', 'رفع حزمة المحتوى'),
          subtitle: tr(
            context,
            'ZIP packs can be applied. JSON and Markdown are dry-run only.',
            'يمكن تطبيق حزم ZIP. ملفات JSON وMarkdown للمعاينة فقط.',
          ),
        ),
        Wrap(
          spacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: busy
                  ? null
                  : () async {
                      try {
                        final selected = await openFile(
                          acceptedTypeGroups: const [
                            XTypeGroup(
                              label: 'ZIP / JSON / Markdown',
                              extensions: ['zip', 'json', 'md'],
                              mimeTypes: ['application/zip', 'application/json', 'text/markdown'],
                              uniformTypeIdentifiers: ['public.zip-archive', 'public.json', 'net.daringfireball.markdown'],
                            ),
                          ],
                        );
                        if (mounted && selected != null) {
                          setState(() {
                            file = selected;
                            dryRun = true;
                            publish = false;
                          });
                        }
                      } catch (e) {
                        if (context.mounted) showAdminError(context, e);
                      }
                    },
              icon: const Icon(Icons.attach_file),
              label: Text(file?.name ?? tr(context, 'Choose file', 'اختر ملفًا')),
            ),
            if (file != null)
              TextButton(
                onPressed: busy
                    ? null
                    : () => setState(() {
                        file = null;
                        dryRun = true;
                        publish = false;
                      }),
                child: Text(tr(context, 'Use pasted text', 'استخدم النص الملصق')),
              ),
          ],
        ),
        if (file == null) ...[
          SwitchListTile(title: const Text('Markdown'), value: markdown, onChanged: busy ? null : (v) => setState(() => markdown = v)),
          TextField(
            controller: paste,
            enabled: !busy,
            minLines: 4,
            maxLines: 10,
            textDirection: TextDirection.ltr,
            decoration: InputDecoration(labelText: tr(context, 'Paste pack content', 'ألصق محتوى الحزمة')),
          ),
        ],
        SwitchListTile(
          title: Text(tr(context, 'Dry run', 'تشغيل تجريبي')),
          value: dryRun,
          onChanged: busy || !zip ? null : (v) => setState(() => dryRun = v),
        ),
        if (!dryRun && role != 'EDITOR')
          SwitchListTile(
            title: Text(tr(context, 'Publish imported content', 'نشر المحتوى المستورد')),
            value: publish,
            onChanged: busy ? null : (v) => setState(() => publish = v),
          ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: FilledButton(onPressed: busy ? null : run, child: Text(tr(context, 'Run import', 'تشغيل الاستيراد'))),
        ),
        if (busy) const LinearProgressIndicator(),
        if (report case final output?) _Report(output),
        SectionHeader(tr(context, 'Import history', 'سجل الاستيراد')),
        AsyncStateView(
          value: ref.watch(history),
          retry: () => ref.invalidate(history),
          data: (items) => Column(
            children: [
              if (items.isEmpty) Text(tr(context, 'No runs', 'لا توجد عمليات')),
              for (final item in items)
                ExpansionTile(
                  title: Text(text(item, 'packId')),
                  subtitle: Text('${text(item, 'status')} · ${text(item, 'createdAt')}'),
                  children: [_Report(object(item['report']))],
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Report extends StatelessWidget {
  const _Report(this.report);
  final Json report;
  @override
  Widget build(BuildContext context) {
    final errors = rows(report['errors']);
    final warnings = rows(report['warnings']);
    final ok = report['status'] == 'ok';
    final dryRun = report['dryRun'] == true;
    String amount(String key) => '${rows(report[key]).length}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          tr(context, 'Import result', 'نتيجة الاستيراد'),
          subtitle: text(report, 'status').isEmpty ? text(report, 'code') : text(report, 'status'),
        ),
        for (final (i, en, ar, result) in [
          (1, 'Pack identification', 'تعريف الحزمة', text(report, 'packId')),
          (2, 'Validation errors', 'أخطاء التحقق', '${errors.length}'),
          (3, 'Validation warnings', 'تحذيرات التحقق', '${warnings.length}'),
          (4, 'Assets identified', 'الأصول المحدّدة', amount('assets')),
          (5, 'Create diff', 'سجلات الإنشاء', amount('created')),
          (6, 'Update diff', 'سجلات التحديث', amount('updated')),
          (7, 'Unchanged diff', 'السجلات غير المعدّلة', amount('skipped')),
          (
            8,
            'Database application',
            'التطبيق على قاعدة البيانات',
            dryRun
                ? tr(context, 'Dry run', 'معاينة')
                : ok
                ? tr(context, 'Applied', 'تم التطبيق')
                : tr(context, 'Not applied', 'لم يُطبّق'),
          ),
        ])
          ListTile(
            dense: true,
            leading: Text('$i', style: tabular),
            title: Text(tr(context, en, ar)),
            trailing: Text(result, style: tabular),
          ),
        for (final issue in [...errors, ...warnings])
          ListTile(
            title: Text('${text(issue, 'code')} · ${text(issue, 'file')}'),
            subtitle: Text('${text(issue, 'field')} ${text(issue, 'message')}'),
          ),
      ],
    );
  }
}
