import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/l10n/locale.dart';
import '../auth/auth_controller.dart';
import 'admin_api.dart';
import 'admin_workbench.dart';

const roles = ['STUDENT', 'COACH', 'EDITOR', 'ADMIN', 'SUPER_ADMIN'];
const statuses = ['OPEN', 'PENDING', 'RESOLVED', 'CLOSED'];
const priorities = ['low', 'normal', 'high', 'urgent'];
Widget filterAdmin(BuildContext context, String title, List<String> options, String selected, ValueChanged<String> change) => DropdownButton<String>(
  value: selected,
  onChanged: (v) {
    if (v != null) change(v);
  },
  items: [
    DropdownMenuItem(value: '', child: Text(title)),
    for (final value in options) DropdownMenuItem(value: value, child: Text(value)),
  ],
);

class AdminOpsPage extends ConsumerStatefulWidget {
  const AdminOpsPage({super.key, required this.users});
  final bool users;
  @override
  ConsumerState<AdminOpsPage> createState() => _AdminOpsState();
}

class _AdminOpsState extends ConsumerState<AdminOpsPage> {
  String filter = '', filter2 = '';
  @override
  Widget build(BuildContext context) {
    final api = ref.watch(adminApiProvider);
    final session = ref.watch(authProvider).asData?.value;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.all(12),
          child: Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              if (widget.users)
                SizedBox(
                  width: 240,
                  child: TextField(
                    onSubmitted: (v) => setState(() => filter = v.trim()),
                    decoration: InputDecoration(labelText: tr(context, 'Search name or email · Enter', 'ابحث بالاسم أو البريد · Enter')),
                  ),
                )
              else
                filterAdmin(context, tr(context, 'All statuses', 'جميع الحالات'), statuses, filter, (v) => setState(() => filter = v)),
              filterAdmin(
                context,
                widget.users ? tr(context, 'All roles', 'جميع الأدوار') : tr(context, 'All priorities', 'جميع الأولويات'),
                widget.users ? roles : priorities,
                filter2,
                (v) => setState(() => filter2 = v),
              ),
            ],
          ),
        ),
        Expanded(
          child: AdminList(
            resource: widget.users ? AdminResource.users : AdminResource.tickets,
            filter: filter,
            filter2: filter2,
            tile: (row, refresh) {
              final id = text(row, 'id');
              if (!widget.users) {
                return ListTile(
                  title: Text(text(row, 'subject')),
                  subtitle: Text('${text(row, 'trackingCode')} · ${text(row, 'status')} · ${text(row, 'priority')}'),
                  onTap: () async {
                    await showDialog<void>(context: context, builder: (_) => _TicketDialog(api, id));
                    refresh();
                  },
                );
              }
              final actorRole = roles.indexOf(session?.role ?? '');
              final targetRole = roles.indexOf(text(row, 'role'));
              final allowed = id != session?.user.id && targetRole >= 0 && actorRole > targetRole;
              final suspended = row['suspendedAt'] != null;
              return ListTile(
                title: Text(text(row, 'name')),
                subtitle: Text('${text(row, 'email')} · ${text(row, 'role')}${suspended ? ' · ${tr(context, 'Suspended', 'معلّق')}' : ''}'),
                trailing: !allowed
                    ? null
                    : PopupMenuButton<String>(
                        itemBuilder: (_) => [
                          PopupMenuItem(
                            value: 'suspend',
                            child: Text(suspended ? tr(context, 'Unsuspend', 'رفع التعليق') : tr(context, 'Suspend', 'تعليق')),
                          ),
                          PopupMenuItem(value: 'revoke', child: Text(tr(context, 'Revoke sessions', 'إلغاء الجلسات'))),
                          if (session?.role == 'SUPER_ADMIN') PopupMenuItem(value: 'role', child: Text(tr(context, 'Change role', 'تغيير الدور'))),
                        ],
                        onSelected: (action) async {
                          try {
                            Json body;
                            if (action == 'role') {
                              final role = await showDialog<String>(
                                context: context,
                                builder: (c) => SimpleDialog(
                                  title: Text(tr(c, 'Choose a role', 'اختر دورًا')),
                                  children: [
                                    for (final role in roles) SimpleDialogOption(onPressed: () => Navigator.pop(c, role), child: Text(role)),
                                  ],
                                ),
                              );
                              if (role == null || !context.mounted) return;
                              body = {'role': role};
                            } else {
                              body = action == 'suspend' ? {'suspended': !suspended} : {'revokeSessions': true};
                            }
                            if (await confirmAdmin(context, 'Apply this account change?', 'تطبيق هذا التغيير على الحساب؟')) {
                              await api.save(AdminResource.users, body, id: id);
                              refresh();
                            }
                          } catch (e) {
                            if (context.mounted) showAdminError(context, e);
                          }
                        },
                      ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _TicketDialog extends StatefulWidget {
  const _TicketDialog(this.api, this.id);
  final AdminApi api;
  final String id;
  @override
  State<_TicketDialog> createState() => _TicketState();
}

class _TicketState extends State<_TicketDialog> {
  late Future<Json> ticket = widget.api.detail(AdminResource.tickets, widget.id);
  final reply = TextEditingController();
  bool busy = false;
  String? error;
  @override
  void dispose() {
    reply.dispose();
    super.dispose();
  }

  Future<void> change(Future<void> Function() action) async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await action();
      if (mounted) setState(() => ticket = widget.api.detail(AdminResource.tickets, widget.id));
    } catch (e) {
      if (mounted) setState(() => error = adminError(context, e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(tr(context, 'Ticket thread', 'محادثة التذكرة')),
    content: SizedBox(
      width: 560,
      child: FutureBuilder(
        future: ticket,
        builder: (context, snapshot) {
          if (snapshot.hasError) return Text(adminError(context, snapshot.error!));
          final row = snapshot.data;
          if (row == null) return const LinearProgressIndicator();
          Widget update(String key, List<String> options) => DropdownButton<String>(
            value: text(row, key),
            onChanged: busy
                ? null
                : (value) {
                    if (value != null) change(() => widget.api.save(AdminResource.tickets, {key: value}, id: widget.id));
                  },
            items: [for (final option in options) DropdownMenuItem(value: option, child: Text(option))],
          );
          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('${text(row, 'trackingCode')} · ${text(row, 'subject')}', style: Theme.of(context).textTheme.titleMedium),
                Text('${text(row, 'name')} · ${text(row, 'email')}'),
                SelectableText(text(row, 'message')),
                Wrap(spacing: 12, children: [update('status', statuses), update('priority', priorities)]),
                for (final message in rows(row['messages']).reversed)
                  ListTile(title: Text(text(message, 'body')), subtitle: Text(text(message, 'createdAt'))),
                TextField(
                  controller: reply,
                  enabled: !busy,
                  maxLines: 4,
                  maxLength: 5000,
                  decoration: InputDecoration(labelText: tr(context, 'Reply stored in ticket thread', 'رد محفوظ في محادثة التذكرة')),
                ),
                FilledButton(
                  onPressed: busy
                      ? null
                      : () {
                          if (reply.text.trim().isNotEmpty) {
                            change(() async {
                              await widget.api.reply(widget.id, reply.text.trim());
                              if (mounted) reply.clear();
                            });
                          }
                        },
                  child: Text(tr(context, 'Save reply', 'حفظ الرد')),
                ),
                if (error case final message?) Text(message),
              ],
            ),
          );
        },
      ),
    ),
    actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(tr(context, 'Close', 'إغلاق')))],
  );
}
