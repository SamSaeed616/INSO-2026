import 'package:flutter/material.dart';
import '../../core/l10n/locale.dart';
import 'admin_api.dart';
import 'admin_content_pages.dart';
import 'admin_editor.dart';

class AdminBillingPage extends StatelessWidget {
  const AdminBillingPage({super.key});
  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 2,
    child: Column(
      children: [
        TabBar(
          tabs: [
            Tab(text: tr(context, 'Plans', 'الخطط')),
            Tab(text: tr(context, 'Coupons', 'القسائم')),
          ],
        ),
        Expanded(
          child: TabBarView(
            children: [
              AdminCrudPage(
                AdminResource.plans,
                fields: const [
                  slugField,
                  AdminField('nameEn', 'English name', 'الاسم بالإنجليزية'),
                  AdminField('nameAr', 'Arabic name', 'الاسم بالعربية'),
                  AdminField('descriptionEn', 'English description', 'الوصف بالإنجليزية'),
                  AdminField('descriptionAr', 'Arabic description', 'الوصف بالعربية'),
                  AdminField('priceMonthlyCents', 'Monthly price (cents)', 'السعر الشهري (سنت)', FieldKind.integer, 0),
                  AdminField('priceAnnualCents', 'Annual price (cents)', 'السعر السنوي (سنت)', FieldKind.integer, 0),
                  AdminField('currency', 'Currency code', 'رمز العملة', FieldKind.text, 'USD'),
                  AdminField('visible', 'Visible', 'ظاهر', FieldKind.boolean, true),
                  AdminField('features', 'Features (JSON array of ar/en pairs)', 'الميزات (JSON)', FieldKind.json, []),
                  AdminField('quotas', 'Quotas (JSON object)', 'الحصص (JSON)', FieldKind.json, {}),
                  AdminField('sortOrder', 'Sort order', 'الترتيب', FieldKind.integer, 0),
                ],
                label: (r) => text(r, 'slug'),
                subtitle: (r) => text(r, 'id'),
              ),
              AdminCrudPage(
                AdminResource.coupons,
                fields: const [
                  AdminField('code', 'Code', 'الرمز'),
                  AdminField('planId', 'Plan ID', 'معرّف الخطة'),
                  AdminField('durationDays', 'Duration (days)', 'المدة بالأيام', FieldKind.integer, 30),
                  AdminField('maxUses', 'Maximum uses', 'عدد الاستخدامات الأقصى', FieldKind.integer, 1),
                  AdminField('expiresAt', 'Expiry (ISO 8601, optional)', 'الانتهاء (ISO 8601، اختياري)', FieldKind.nullable),
                  AdminField('revokedAt', 'Revocation (ISO 8601, optional)', 'الإلغاء (ISO 8601، اختياري)', FieldKind.nullable),
                ],
                label: (r) => text(r, 'code'),
                subtitle: (r) => '${r['uses']} / ${r['maxUses']}',
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class AdminChangelogPage extends StatelessWidget {
  const AdminChangelogPage({super.key});
  @override
  Widget build(BuildContext context) => AdminCrudPage(
    AdminResource.changelog,
    deletable: true,
    fields: [
      slugField,
      ...titleFields,
      ...bodyFields,
      const AdminField('kind', 'Category: feature / content / lab / fix', 'الفئة: feature / content / lab / fix', FieldKind.text, 'content'),
      AdminField('publishedAt', 'Publish date (ISO 8601)', 'تاريخ النشر (ISO 8601)', FieldKind.text, DateTime.now().toUtc().toIso8601String()),
    ],
    label: (r) => text(r, 'slug'),
    subtitle: (r) => '${r['kind']} · ${r['publishedAt']}',
  );
}
