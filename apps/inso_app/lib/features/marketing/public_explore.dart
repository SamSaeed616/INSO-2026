import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../auth/auth_controller.dart';
import 'public_data.dart';
import 'public_page_widgets.dart';

class SyllabusPage extends ConsumerWidget {
  const SyllabusPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final role = ref.watch(authProvider).valueOrNull?.role;
    final canImport = role == 'ADMIN' || role == 'SUPER_ADMIN';
    String l(String en, String ar) => local(context, en, ar);
    return MarketingPage(
      label: l('LEARNING MAP', 'خارطة التعلّم'),
      title: l('Syllabus explorer', 'مستكشف المنهج'),
      subtitle: l(
        'Browse the topic hierarchy and see what has been published for each topic.',
        'تصفّح تسلسل الموضوعات واطّلع على المواد المنشورة لكل موضوع.',
      ),
      children: [
        ref
            .watch(publicSyllabus)
            .when(
              loading: () => pageLoading(context),
              error: (_, _) => PageNotice(
                icon: Icons.cloud_off_outlined,
                message: l(
                  'The syllabus could not be loaded.',
                  'تعذّر تحميل المنهج.',
                ),
                retry: () => ref.invalidate(publicSyllabus),
              ),
              data: (rows) => rows.isEmpty
                  ? PageNotice(
                      icon: Icons.account_tree_outlined,
                      message: l(
                        'No syllabus topics have been published yet.',
                        'لم تُنشر أي موضوعات في المنهج بعد.',
                      ),
                    )
                  : _TopicMap(rows: rows),
            ),
        if (canImport)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: pageLink(
              context,
              '/admin/import',
              'Import syllabus content',
              'استيراد محتوى المنهج',
            ),
          ),
      ],
    );
  }
}

class _TopicMap extends StatelessWidget {
  const _TopicMap({required this.rows});
  final List<PublicRow> rows;

  @override
  Widget build(BuildContext context) {
    final slugs = {for (final row in rows) row['slug'] as String: row};
    final children = <String?, List<PublicRow>>{};
    for (final row in rows) {
      final parent = row['parentSlug'] as String?;
      (children[slugs.containsKey(parent) ? parent : null] ??= []).add(row);
    }
    final visited = <String>{};
    final ordered = <(PublicRow, int)>[];
    void add(PublicRow row, int depth) {
      final slug = row['slug'] as String;
      if (!visited.add(slug)) return;
      ordered.add((row, depth));
      for (final child in children[slug] ?? const []) {
        add(child, depth + 1);
      }
    }

    for (final root in children[null] ?? const []) {
      add(root, 0);
    }
    for (final row in rows) {
      add(row, 0);
    }
    final lessons = rows.fold<int>(
      0,
      (total, row) => total + _count(row, 'lessonCount'),
    );
    final problems = rows.fold<int>(
      0,
      (total, row) => total + _count(row, 'problemCount'),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        PagePanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 10,
            children: [
              SectionTitle(
                local(context, 'Published content', 'المحتوى المنشور'),
              ),
              _CountLabels(lessons: lessons, problems: problems),
            ],
          ),
        ),
        for (final (row, depth) in ordered)
          Padding(
            padding: EdgeInsetsDirectional.only(
              start: depth.clamp(0, 3) * 12.0,
            ),
            child: PagePanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 8,
                children: [
                  Row(
                    spacing: 10,
                    children: [
                      Icon(
                        depth == 0
                            ? Icons.account_tree_outlined
                            : Icons.subdirectory_arrow_right,
                        textDirection: Directionality.of(context),
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      Expanded(
                        child: SectionTitle(translated(context, row, 'title')),
                      ),
                    ],
                  ),
                  if (translated(context, row, 'summary').isNotEmpty)
                    Text(translated(context, row, 'summary')),
                  _CountLabels(
                    lessons: _count(row, 'lessonCount'),
                    problems: _count(row, 'problemCount'),
                  ),
                  if (row['prerequisiteSlugs']
                      case final List<dynamic> prerequisites
                      when prerequisites.any(slugs.containsKey))
                    Text(
                      '${local(context, 'Prerequisites:', 'المتطلبات السابقة:')} ${prerequisites.where(slugs.containsKey).map((slug) => translated(context, slugs[slug]!, 'title')).join(local(context, ', ', '، '))}',
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  int _count(PublicRow row, String key) => (row[key] as num).toInt();
}

class _CountLabels extends StatelessWidget {
  const _CountLabels({required this.lessons, required this.problems});
  final int lessons, problems;
  @override
  Widget build(BuildContext context) {
    final format = MaterialLocalizations.of(context).formatDecimal;
    return Wrap(
      spacing: 18,
      runSpacing: 6,
      children: [
        Text(
          local(
            context,
            'Lessons: ${format(lessons)}',
            'الدروس: ${format(lessons)}',
          ),
        ),
        Text(
          local(
            context,
            'Problems: ${format(problems)}',
            'المسائل: ${format(problems)}',
          ),
        ),
      ],
    );
  }
}

const _tags = <String, (String, String, IconData)>{
  'feature': ('Feature', 'ميزة', Icons.auto_awesome_outlined),
  'content': ('Content', 'محتوى', Icons.menu_book_outlined),
  'lab': ('Lab', 'مختبر', Icons.science_outlined),
  'fix': ('Fix', 'إصلاح', Icons.build_outlined),
};

class ChangelogPage extends ConsumerStatefulWidget {
  const ChangelogPage({super.key});
  @override
  ConsumerState<ChangelogPage> createState() => _ChangelogPageState();
}

class _ChangelogPageState extends ConsumerState<ChangelogPage> {
  String? tag;

  @override
  Widget build(BuildContext context) {
    String l(String en, String ar) => local(context, en, ar);
    return MarketingPage(
      maxWidth: 840,
      label: l('RELEASE NOTES', 'ملاحظات الإصدارات'),
      title: l('Changelog', 'سجل التغييرات'),
      subtitle: l(
        'See what changed across the platform, from content and labs to new features and fixes.',
        'تابع تغييرات المنصة، من المحتوى والمختبرات إلى الميزات الجديدة والإصلاحات.',
      ),
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ChoiceChip(
              label: Text(l('All updates', 'كل التحديثات')),
              selected: tag == null,
              onSelected: (_) => setState(() => tag = null),
            ),
            for (final MapEntry(key: key, value: (en, ar, icon))
                in _tags.entries)
              ChoiceChip(
                avatar: Icon(icon, size: 18),
                label: Text(l(en, ar)),
                selected: tag == key,
                onSelected: (selected) =>
                    setState(() => tag = selected ? key : null),
              ),
          ],
        ),
        ref
            .watch(publicChangelog)
            .when(
              loading: () => pageLoading(context),
              error: (_, _) => PageNotice(
                icon: Icons.cloud_off_outlined,
                message: l(
                  'Release notes could not be loaded.',
                  'تعذّر تحميل ملاحظات الإصدارات.',
                ),
                retry: () => ref.invalidate(publicChangelog),
              ),
              data: (rows) {
                final filtered = rows
                    .where((row) => tag == null || row['tag'] == tag)
                    .toList();
                if (filtered.isEmpty) {
                  return PageNotice(
                    icon: Icons.history_rounded,
                    message: rows.isEmpty
                        ? l(
                            'There are no published updates yet.',
                            'لا توجد تحديثات منشورة بعد.',
                          )
                        : l(
                            'No published updates match this filter.',
                            'لا توجد تحديثات منشورة تطابق هذا التصنيف.',
                          ),
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 12,
                  children: [for (final row in filtered) _Release(row: row)],
                );
              },
            ),
      ],
    );
  }
}

class _Release extends StatelessWidget {
  const _Release({required this.row});
  final PublicRow row;
  @override
  Widget build(BuildContext context) {
    final date = DateTime.parse(row['publishedAt'] as String).toLocal();
    final category = _tags[row['tag']];
    return DecoratedBox(
      decoration: BoxDecoration(
        border: BorderDirectional(
          start: BorderSide(
            color: Theme.of(context).colorScheme.primary,
            width: 2,
          ),
        ),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.only(start: 14),
        child: PagePanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 10,
            children: [
              Wrap(
                spacing: 14,
                runSpacing: 6,
                children: [
                  Text(
                    MaterialLocalizations.of(context).formatMediumDate(date),
                  ),
                  if (category case (final en, final ar, _))
                    Text(local(context, en, ar)),
                ],
              ),
              SectionTitle(translated(context, row, 'title')),
              SelectableText(translated(context, row, 'body')),
            ],
          ),
        ),
      ),
    );
  }
}
