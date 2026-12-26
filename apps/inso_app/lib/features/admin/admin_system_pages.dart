import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/l10n/locale.dart';
import '../student_shared/student_widgets.dart';
import '../auth/auth_controller.dart';
import 'admin_api.dart';
import 'admin_editor.dart';
import 'admin_workbench.dart';

final _settings = FutureProvider.autoDispose.family<Json, bool>((ref, ai) => ref.watch(adminApiProvider).settings(ai: ai));
const _aiFields = [
  AdminField('systemPrompt', 'System prompt', 'تعليمات النظام', FieldKind.multiline),
  AdminField('maxTokens', 'Maximum output tokens', 'الحد الأقصى لرموز الإخراج', FieldKind.integer, 800),
  AdminField('temperatureMilli', 'Temperature × 1000', 'درجة الحرارة × ١٠٠٠', FieldKind.integer, 400),
  AdminField('visionEnabled', 'Enable vision', 'تفعيل الرؤية', FieldKind.boolean),
  AdminField('marketingHelper', 'Marketing helper', 'مساعد التسويق', FieldKind.boolean),
  AdminField('quotas', 'Quotas (JSON)', 'الحصص (JSON)', FieldKind.json, {}),
];
const _siteFields = [
  AdminField('maintenanceMode', 'Maintenance mode', 'وضع الصيانة', FieldKind.boolean),
  AdminField('registrationOpen', 'Registration open', 'التسجيل مفتوح', FieldKind.boolean, true),
  AdminField('defaultLocale', 'Default locale: en / ar', 'اللغة الافتراضية: en / ar', FieldKind.text, 'en'),
  AdminField('announcementEnabled', 'Show notice', 'عرض الإعلان', FieldKind.boolean),
  AdminField('announcementEn', 'English notice', 'الإعلان بالإنجليزية'),
  AdminField('announcementAr', 'Arabic notice', 'الإعلان بالعربية'),
];

class AdminSystemPage extends ConsumerWidget {
  const AdminSystemPage({super.key, required this.ai});
  final bool ai;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final superAdmin = ref.watch(authProvider).asData?.value?.role == 'SUPER_ADMIN';
    final provider = _settings(ai);
    return Column(
      children: [
        if (superAdmin)
          AsyncStateView(
            value: ref.watch(provider),
            retry: () => ref.invalidate(provider),
            data: (row) => Padding(
              padding: const EdgeInsetsDirectional.all(12),
              child: Column(
                children: [
                  if (ai)
                    ListTile(
                      title: Text('${text(row, 'provider')} · ${text(row, 'model')}'),
                      subtitle: Text(
                        '${tr(context, 'Vision model', 'نموذج الرؤية')}: ${text(row, 'visionModel')}\n${tr(context, 'Deployment API key', 'مفتاح API في إعدادات النشر')}: ${row['hasApiKey'] == true ? text(row, 'maskedKey') : tr(context, 'Not configured', 'غير مهيّأ')}\n${tr(context, 'Gemini is ready: set AI_PROVIDER=gemini and AI_API_KEY in the server .env, then restart the API. The key is never stored in the database or shown here.', 'Gemini جاهز: ضع AI_PROVIDER=gemini ومفتاح AI_API_KEY في ملف .env على السيرفر ثم اعد تشغيل API. لا يحفظ المفتاح في قاعدة البيانات ولا يعرض هنا.')}',
                      ),
                    ),
                  if (!ai)
                    ListTile(
                      title: Text(tr(context, 'Maintenance mode', 'وضع الصيانة')),
                      subtitle: Text(row['maintenanceMode'] == true ? tr(context, 'Enabled', 'مفعّل') : tr(context, 'Disabled', 'معطّل')),
                    ),
                  FilledButton(
                    onPressed: () async {
                      final api = ref.read(adminApiProvider);
                      final changed = await editAdmin(context, tr(context, 'Edit settings', 'تحرير الإعدادات'), ai ? _aiFields : _siteFields, row, (
                        data,
                      ) async {
                        if (!ai && data['maintenanceMode'] != row['maintenanceMode']) {
                          final cancelled = tr(context, 'Maintenance change not confirmed', 'لم يُؤكّد تغيير وضع الصيانة');
                          if (!await confirmAdmin(context, 'Change maintenance mode?', 'تغيير وضع الصيانة؟')) throw FormatException(cancelled);
                        }
                        await api.saveSettings(data, ai: ai);
                      });
                      if (changed == true && context.mounted) ref.invalidate(provider);
                    },
                    child: Text(tr(context, 'Edit settings', 'تحرير الإعدادات')),
                  ),
                ],
              ),
            ),
          ),
        if (ai)
          Expanded(
            child: AdminList(
              resource: AdminResource.usage,
              tile: (row, _) => ListTile(
                title: Text('${text(row, 'provider')} · ${text(row, 'model')}'),
                subtitle: Text(
                  tr(
                    context,
                    'Requests: ${row['requests']} · Tokens in/out: ${row['promptTokens']}/${row['completionTokens']} · Estimated mUSD: ${row['costUsdMilli']}',
                    'الطلبات: ${row['requests']} · رموز الإدخال/الإخراج: ${row['promptTokens']}/${row['completionTokens']} · التكلفة المقدّرة بأجزاء الألف من الدولار: ${row['costUsdMilli']}',
                  ),
                  style: tabular,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class AdminAuditPage extends StatelessWidget {
  const AdminAuditPage({super.key});
  @override
  Widget build(BuildContext context) => AdminList(
    resource: AdminResource.audit,
    tile: (row, _) => ListTile(
      title: Text('${text(row, 'action')} · ${text(row, 'entityType')}'),
      subtitle: Text('${text(row, 'entityId')}\n${text(row, 'actorId')} · ${text(row, 'createdAt')}', style: tabular),
    ),
  );
}
