import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/l10n/locale.dart';
import '../student_shared/student_content.dart' show localized;
import 'admin_api.dart';
import 'admin_editor.dart';
import 'admin_workbench.dart';

const titleFields = [AdminField('titleEn', 'English title', 'العنوان بالإنجليزية'), AdminField('titleAr', 'Arabic title', 'العنوان بالعربية')];
const bodyFields = [
  AdminField('bodyEn', 'English Markdown / LaTeX', 'النص بالإنجليزية', FieldKind.multiline),
  AdminField('bodyAr', 'Arabic Markdown / LaTeX', 'النص بالعربية', FieldKind.multiline),
];
const slugField = AdminField('slug', 'Slug', 'المعرّف');
const topicField = AdminField('topicSlug', 'Topic slug', 'معرّف الموضوع');
const statusField = AdminField(
  'status',
  'Status: draft / review / published / archived',
  'الحالة: draft / review / published / archived',
  FieldKind.text,
  'draft',
);
const publishedField = AdminField('published', 'Published', 'منشور', FieldKind.boolean);
const contentFields = {
  AdminResource.syllabus: [
    slugField,
    ...titleFields,
    AdminField('parentSlug', 'Parent slug (blank for root)', 'معرّف الأصل (فارغ للجذر)', FieldKind.nullable),
    AdminField('kind', 'Kind: unit / topic', 'النوع: unit / topic', FieldKind.text, 'topic'),
    AdminField('summaryEn', 'English summary', 'ملخّص بالإنجليزية'),
    AdminField('summaryAr', 'Arabic summary', 'ملخّص بالعربية'),
    AdminField('sortOrder', 'Sort order', 'الترتيب', FieldKind.integer, 0),
    AdminField('prerequisiteSlugs', 'Prerequisite slugs (JSON array)', 'معرّفات المتطلبات (JSON)', FieldKind.json, []),
    publishedField,
  ],
  AdminResource.lessons: [slugField, topicField, ...titleFields, ...bodyFields, statusField],
  AdminResource.problems: [
    slugField,
    topicField,
    ...titleFields,
    statusField,
    AdminField('track', 'Track: theory / experimental', 'المسار: theory / experimental', FieldKind.text, 'theory'),
    AdminField('year', 'Year (optional)', 'السنة (اختيارية)', FieldKind.optionalInteger),
    AdminField('difficulty', 'Difficulty (1–5)', 'الصعوبة (١–٥)', FieldKind.integer, 1),
    AdminField('parts', 'Parts with hints, answer and rubric (JSON)', 'الأجزاء والتلميحات والإجابة ومعايير التقييم (JSON)', FieldKind.json, []),
  ],
  AdminResource.exams: [
    slugField,
    ...titleFields,
    AdminField('durationMinutes', 'Duration (minutes)', 'المدة بالدقائق', FieldKind.integer, 60),
    AdminField('sections', 'Sections: key, titleEn, titleAr, problemIds (JSON)', 'الأقسام ومعرّفات المسائل (JSON)', FieldKind.json, []),
    publishedField,
  ],
};

class AdminContentPage extends ConsumerWidget {
  const AdminContentPage(this.resource, {super.key});
  final AdminResource resource;
  @override
  Widget build(BuildContext context, WidgetRef ref) => AdminCrudPage(
    resource,
    fields: contentFields[resource]!,
    deletable: true,
    label: (row) {
      final value = localized(context, row, 'title');
      return value.isEmpty ? text(row, 'slug') : value;
    },
    subtitle: (row) => [text(row, 'slug'), text(row, 'parentSlug'), text(row, 'status')].where((s) => s.isNotEmpty).join(' · '),
  );
}

class AdminCrudPage extends ConsumerWidget {
  const AdminCrudPage(this.resource, {super.key, required this.fields, required this.label, this.subtitle, this.deletable = false});
  final AdminResource resource;
  final List<AdminField> fields;
  final String Function(Json) label;
  final String Function(Json)? subtitle;
  final bool deletable;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final api = ref.watch(adminApiProvider);
    final versioned = resource == AdminResource.lessons || resource == AdminResource.problems;
    Future<void> edit([Json? item]) async {
      try {
        final id = item == null ? null : text(item, 'id');
        final current = id != null && versioned ? await api.detail(resource, id) : item ?? const <String, dynamic>{};
        if (!context.mounted) return;
        await editAdmin(
          context,
          item == null ? tr(context, 'New record', 'سجل جديد') : label(current),
          fields,
          current,
          (body) => api.save(resource, body, id: id),
          preview: resource == AdminResource.lessons,
        );
      } catch (e) {
        if (context.mounted) showAdminError(context, e);
      }
    }

    return AdminList(
      resource: resource,
      add: edit,
      tile: (row, refresh) {
        final id = text(row, 'id');
        return ListTile(
          title: Text(label(row)),
          subtitle: subtitle == null ? null : Text(subtitle!(row)),
          onTap: () async {
            await edit(row);
            refresh();
          },
          trailing: PopupMenuButton<String>(
            itemBuilder: (_) => [
              PopupMenuItem(value: 'edit', child: Text(tr(context, 'Edit', 'تحرير'))),
              if (versioned) ...[
                PopupMenuItem(value: 'publish', child: Text(tr(context, 'Publish', 'نشر'))),
                PopupMenuItem(value: 'revisions', child: Text(tr(context, 'Revisions', 'المراجعات'))),
              ],
              if (deletable) PopupMenuItem(value: 'delete', child: Text(tr(context, 'Delete', 'حذف'))),
            ],
            onSelected: (action) async {
              try {
                if (action == 'edit') {
                  await edit(row);
                  refresh();
                  return;
                }
                if (action == 'publish' && await confirmAdmin(context, 'Publish this content?', 'نشر هذا المحتوى؟')) await api.publish(resource, id);
                if (action == 'delete' &&
                    context.mounted &&
                    await confirmAdmin(context, 'Permanently delete this record?', 'حذف هذا السجل نهائيًا؟')) {
                  await api.remove(resource, id);
                }
                if (action == 'revisions') {
                  final revisions = await api.list(AdminResource.revisions, {
                    'entityType': resource == AdminResource.lessons ? 'lesson' : 'problem',
                    'entityId': id,
                  });
                  if (!context.mounted) return;
                  final selected = await showDialog<String>(
                    context: context,
                    builder: (c) => SimpleDialog(
                      title: Text(tr(c, 'Select revision to restore', 'اختر مراجعة لاستعادتها')),
                      children: [
                        if (revisions.isEmpty) SimpleDialogOption(child: Text(tr(c, 'No revisions', 'لا توجد مراجعات'))),
                        for (final revision in revisions)
                          SimpleDialogOption(
                            onPressed: () => Navigator.pop(c, text(revision, 'id')),
                            child: Text('v${text(revision, 'version')} · ${text(revision, 'createdAt')}'),
                          ),
                      ],
                    ),
                  );
                  if (selected != null &&
                      context.mounted &&
                      await confirmAdmin(context, 'Restore this revision as a new version?', 'استعادة هذه المراجعة كنسخة جديدة؟')) {
                    await api.restore(selected);
                  }
                }
                refresh();
              } catch (e) {
                if (context.mounted) showAdminError(context, e);
              }
            },
          ),
        );
      },
    );
  }
}
