import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/config/app_config.dart';
import '../../core/l10n/locale.dart';
import 'admin_api.dart';
import 'admin_workbench.dart';

class AdminMediaPage extends ConsumerWidget {
  const AdminMediaPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final api = ref.watch(adminApiProvider);
    return AdminList(
      resource: AdminResource.media,
      add: () async {
        try {
          final file = await openFile(
            acceptedTypeGroups: const [
              XTypeGroup(
                label: 'PNG / JPEG / WebP',
                extensions: ['png', 'jpg', 'jpeg', 'webp'],
                mimeTypes: ['image/png', 'image/jpeg', 'image/webp'],
                uniformTypeIdentifiers: ['public.png', 'public.jpeg', 'org.webmproject.webp'],
              ),
            ],
          );
          if (file == null) return;
          const max = 5 * 1024 * 1024;
          final ext = file.name.split('.').last.toLowerCase();
          if (await file.length() >= max || !['png', 'jpg', 'jpeg', 'webp'].contains(ext)) throw const FormatException('INVALID_MEDIA');
          final bytes = await file.readAsBytes();
          if (bytes.length >= max) throw const FormatException('INVALID_MEDIA');
          await api.media(file.name, bytes, 'image/${ext == 'jpg' ? 'jpeg' : ext}');
        } catch (e) {
          if (context.mounted) showAdminError(context, e);
        }
      },
      tile: (row, refresh) {
        final base = AppConfig.apiBaseUrl.replaceFirst(RegExp(r'/$'), '');
        final url = '$base/api/media/${text(row, 'sha256')}';
        return ListTile(
          title: Text(text(row, 'originalName')),
          subtitle: Text(text(row, 'mime')),
          onTap: () => showDialog<void>(
            context: context,
            builder: (_) => AlertDialog(
              title: Text(text(row, 'originalName')),
              content: SizedBox(
                width: 500,
                height: 320,
                child: Image.network(
                  url,
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => Center(child: Text(tr(context, 'Preview unavailable', 'المعاينة غير متاحة'))),
                ),
              ),
            ),
          ),
          trailing: PopupMenuButton<int>(
            itemBuilder: (_) => [
              PopupMenuItem(value: 0, child: Text(tr(context, 'Copy URL', 'نسخ الرابط'))),
              PopupMenuItem(value: 1, child: Text(tr(context, 'Copy Markdown', 'نسخ Markdown'))),
              PopupMenuItem(value: 2, child: Text(tr(context, 'Delete', 'حذف'))),
            ],
            onSelected: (action) async {
              try {
                if (action < 2) {
                  await Clipboard.setData(ClipboardData(text: action == 0 ? url : '![]($url)'));
                } else if (await confirmAdmin(
                  context,
                  'Remove this asset from the library? Existing links may break.',
                  'إزالة هذا الأصل؟ قد تتعطّل الروابط الحالية.',
                )) {
                  await api.remove(AdminResource.media, text(row, 'id'));
                  refresh();
                }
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
