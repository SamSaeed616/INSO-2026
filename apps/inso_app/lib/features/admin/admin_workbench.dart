import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/l10n/locale.dart';
import '../student_shared/student_widgets.dart';
import 'admin_api.dart';

const pretty = JsonEncoder.withIndent('  ');
String adminError(BuildContext context, Object error) {
  final data = error is DioException ? object(error.response?.data) : const <String, dynamic>{};
  final code = text(data, 'code');
  final fields = rows(data['issues']).map((e) => '${e['path']}: ${e['code']}').join('\n');
  return '${tr(context, 'Request failed', 'تعذّر إكمال الطلب')}${code.isEmpty ? '' : ' · $code'}${fields.isEmpty ? '' : '\n$fields'}';
}

void showAdminError(BuildContext context, Object error) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(adminError(context, error))));
Future<bool> confirmAdmin(BuildContext context, String en, String ar) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr(context, en, ar)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(tr(context, 'Cancel', 'إلغاء'))),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(tr(context, 'Confirm', 'تأكيد'))),
        ],
      ),
    ) ??
    false;

typedef AdminQuery = (AdminResource, String, String, int);
final listAdmin = FutureProvider.autoDispose.family<List<Json>, AdminQuery>((ref, task) {
  final (resource, filter, filter2, offset) = task;
  return ref
      .watch(adminApiProvider)
      .list(
        resource,
        resource == AdminResource.syllabus || resource == AdminResource.runs
            ? null
            : {
                'limit': 50,
                'offset': offset,
                if (resource == AdminResource.users && filter.isNotEmpty) 'search': filter,
                if (resource == AdminResource.users && filter2.isNotEmpty) 'role': filter2,
                if (resource == AdminResource.tickets && filter.isNotEmpty) 'status': filter,
                if (resource == AdminResource.tickets && filter2.isNotEmpty) 'priority': filter2,
              },
      );
});

class AdminList extends ConsumerStatefulWidget {
  const AdminList({super.key, required this.resource, required this.tile, this.add, this.filter = '', this.filter2 = ''});
  final AdminResource resource;
  final String filter, filter2;
  final Widget Function(Json, VoidCallback) tile;
  final Future<void> Function()? add;
  @override
  ConsumerState<AdminList> createState() => _AdminListState();
}

class _AdminListState extends ConsumerState<AdminList> {
  int offset = 0;
  bool adding = false;
  @override
  void didUpdateWidget(covariant AdminList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.filter != widget.filter || oldWidget.filter2 != widget.filter2 || oldWidget.resource != widget.resource) offset = 0;
  }

  @override
  Widget build(BuildContext context) {
    final provider = listAdmin((widget.resource, widget.filter, widget.filter2, offset));
    void refresh() {
      if (mounted) ref.invalidate(provider);
    }

    return AsyncStateView(
      value: ref.watch(provider),
      retry: refresh,
      data: (items) => ListView(
        padding: const EdgeInsetsDirectional.all(16),
        children: [
          Wrap(
            spacing: 8,
            children: [
              if (widget.add case final add?)
                FilledButton.icon(
                  onPressed: adding
                      ? null
                      : () async {
                          setState(() => adding = true);
                          try {
                            await add();
                            refresh();
                          } finally {
                            if (mounted) setState(() => adding = false);
                          }
                        },
                  icon: const Icon(Icons.add),
                  label: Text(tr(context, 'New', 'جديد')),
                ),
              IconButton(tooltip: tr(context, 'Refresh', 'تحديث'), onPressed: refresh, icon: const Icon(Icons.refresh)),
            ],
          ),
          if (items.isEmpty) EmptyScienceState(title: tr(context, 'No records', 'لا توجد سجلات')),
          for (final item in items) widget.tile(item, refresh),
          if (widget.resource != AdminResource.syllabus && widget.resource != AdminResource.runs && (offset > 0 || items.length == 50))
            Wrap(
              spacing: 8,
              children: [
                OutlinedButton(onPressed: offset == 0 ? null : () => setState(() => offset -= 50), child: Text(tr(context, 'Previous', 'السابق'))),
                OutlinedButton(onPressed: items.length < 50 ? null : () => setState(() => offset += 50), child: Text(tr(context, 'Next', 'التالي'))),
              ],
            ),
        ],
      ),
    );
  }
}
