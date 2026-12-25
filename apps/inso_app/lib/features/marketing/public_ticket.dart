import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/network/api_client.dart';
import 'public_faq.dart';
import 'public_page_widgets.dart';
import 'public_ticket_attachment.dart';

const _priorities = {
  'low': ('Low', 'منخفضة'),
  'normal': ('Normal', 'عادية'),
  'high': ('High', 'عالية'),
  'urgent': ('Urgent', 'عاجلة'),
};

class SupportTicketForm extends ConsumerStatefulWidget {
  const SupportTicketForm({super.key});
  @override
  ConsumerState<SupportTicketForm> createState() => _SupportTicketFormState();
}

class _SupportTicketFormState extends ConsumerState<SupportTicketForm> {
  final _form = GlobalKey<FormState>();
  final _fields = {
    for (final key in ['name', 'email', 'subject', 'message', 'website'])
      key: TextEditingController(),
  };
  String? _category, _tracking, _error;
  String _priority = 'normal';
  bool _sending = false, _picking = false;
  TicketAttachment? _attachment;
  CancelToken? _cancel;
  int? _retryAfter;

  @override
  void dispose() {
    _cancel?.cancel();
    for (final field in _fields.values) {
      field.dispose();
    }
    super.dispose();
  }

  Future<void> _pick() async {
    if (_picking || _sending) return;
    setState(() {
      _picking = true;
      _error = null;
    });
    try {
      final file = await TicketAttachment.pick();
      if (mounted && file != null) setState(() => _attachment = file);
    } on AttachmentError catch (error) {
      if (mounted) {
        setState(
          () => _error = error == AttachmentError.tooLarge
              ? 'PAYLOAD_TOO_LARGE'
              : 'INVALID_ATTACHMENT',
        );
      }
    } catch (_) {
      if (mounted) setState(() => _error = 'PICKER_FAILED');
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _submit() async {
    if (_sending || _picking || !(_form.currentState?.validate() ?? false)) {
      return;
    }
    setState(() {
      _sending = true;
      _error = null;
      _retryAfter = null;
    });
    final cancel = _cancel = CancelToken();
    try {
      final response = await ref
          .read(apiProvider)
          .post<Map<String, dynamic>>(
            '/api/support/tickets',
            cancelToken: cancel,
            data: FormData.fromMap({
              for (final MapEntry(key: key, value: field) in _fields.entries)
                key: field.text.trim(),
              'category': _category,
              'priority': _priority,
              if (_attachment case final attachment?)
                'attachment': attachment.toMultipart(),
            }),
          );
      final code = response.data?['trackingCode'];
      if (response.statusCode != 201 || code is! String || code.isEmpty) {
        throw const FormatException('Ticket receipt');
      }
      if (!mounted) return;
      for (final field in _fields.values) {
        field.clear();
      }
      setState(() {
        _tracking = code;
        _attachment = null;
        _category = null;
        _priority = 'normal';
      });
    } on DioException catch (error) {
      if (!mounted) return;
      final response = error.response;
      final body = response?.data;
      setState(() {
        _error = switch (response?.statusCode) {
          413 => 'PAYLOAD_TOO_LARGE',
          429 => 'RATE_LIMITED',
          _ =>
            body is Map && body['code'] is String
                ? body['code'] as String
                : 'SEND_FAILED',
        };
        _retryAfter = int.tryParse(
          response?.headers.value('retry-after') ?? '',
        );
      });
    } catch (_) {
      if (mounted) setState(() => _error = 'SEND_FAILED');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  String _errorMessage(BuildContext context, String error) {
    String l(String en, String ar) => local(context, en, ar);
    final seconds = _retryAfter;
    return switch (error) {
      'PAYLOAD_TOO_LARGE' => l(
        'Choose a screenshot under 5 MB.',
        'اختر لقطة شاشة بحجم أقل من 5 ميغابايت.',
      ),
      'INVALID_ATTACHMENT' => l(
        'Choose a valid PNG, JPEG or WebP screenshot.',
        'اختر لقطة شاشة صالحة بصيغة PNG أو JPEG أو WebP.',
      ),
      'PICKER_FAILED' => l(
        'The file picker could not open. You can still send your ticket without a screenshot.',
        'تعذّر فتح منتقي الملفات. لا يزال بإمكانك إرسال التذكرة دون لقطة شاشة.',
      ),
      'INVALID_INPUT' => l(
        'Check the ticket details and try again.',
        'تحقّق من بيانات التذكرة وحاول مجدداً.',
      ),
      'RATE_LIMITED' =>
        seconds != null
            ? l(
                'Too many tickets. Try again in $seconds seconds.',
                'تم إرسال تذاكر كثيرة. حاول مجدداً بعد $seconds ثانية.',
              )
            : l(
                'Too many tickets. Try again later.',
                'تم إرسال تذاكر كثيرة. حاول مجدداً لاحقاً.',
              ),
      _ => l(
        'We could not confirm that your ticket was received. Please try again later.',
        'تعذّر تأكيد استلام تذكرتك. يرجى المحاولة لاحقاً.',
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    String l(String en, String ar) => local(context, en, ar);
    if (_tracking case final tracking?) {
      return PagePanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            Semantics(
              liveRegion: true,
              child: Row(
                spacing: 8,
                children: [
                  const Icon(Icons.check_circle_outline),
                  Expanded(
                    child: SectionTitle(
                      l('Ticket received', 'تم استلام التذكرة'),
                    ),
                  ),
                ],
              ),
            ),
            Text(
              l(
                'Save this tracking number for any follow-up:',
                'احتفظ برقم التتبّع هذا لأي متابعة:',
              ),
            ),
            SelectableText(tracking, textDirection: TextDirection.ltr),
            OutlinedButton(
              onPressed: () => setState(() {
                _tracking = null;
              }),
              child: Text(l('Send another ticket', 'أرسل تذكرة أخرى')),
            ),
          ],
        ),
      );
    }
    final busy = _sending || _picking;
    Widget field(
      String key,
      String label,
      int limit, {
      bool multiline = false,
      bool email = false,
    }) => TextFormField(
      controller: _fields[key],
      enabled: !busy,
      minLines: multiline ? 4 : 1,
      maxLines: multiline ? 8 : 1,
      textDirection: email ? TextDirection.ltr : null,
      keyboardType: email
          ? TextInputType.emailAddress
          : (multiline ? TextInputType.multiline : TextInputType.text),
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
      inputFormatters: [LengthLimitingTextInputFormatter(limit)],
      validator: (text) {
        final value = text?.trim() ?? '';
        if (value.isEmpty) {
          return l('This field is required.', 'هذا الحقل مطلوب.');
        }
        if (value.length > limit) {
          return l(
            'Use at most $limit characters.',
            'استخدم $limit حرفاً كحد أقصى.',
          );
        }
        if (email && !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value)) {
          return l(
            'Enter a valid email address.',
            'أدخل عنوان بريد إلكتروني صالحاً.',
          );
        }
        return null;
      },
    );
    Widget dropdown(
      String? value,
      String label,
      Map<String, (String, String)> items,
      ValueChanged<String?> change,
    ) => DropdownButtonFormField<String>(
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
      items: [
        for (final MapEntry(key: id, value: (en, ar)) in items.entries)
          DropdownMenuItem(
            value: id,
            child: Text(l(en, ar), overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: busy ? null : change,
      validator: (value) =>
          value == null ? l('Choose an option.', 'اختر أحد الخيارات.') : null,
    );
    return PagePanel(
      child: Form(
        key: _form,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 16,
          children: [
            Offstage(
              child: ExcludeFocus(
                child: TextField(
                  controller: _fields['website'],
                  autofillHints: null,
                ),
              ),
            ),
            PageGrid(
              maxColumns: 2,
              children: [
                field('name', l('Name', 'الاسم'), 100),
                field(
                  'email',
                  l('Email', 'البريد الإلكتروني'),
                  254,
                  email: true,
                ),
                dropdown(
                  _category,
                  l('Category', 'الفئة'),
                  supportCategories,
                  (value) => setState(() => _category = value),
                ),
                dropdown(
                  _priority,
                  l('Priority', 'الأولوية'),
                  _priorities,
                  (value) => setState(() => _priority = value ?? 'normal'),
                ),
              ],
            ),
            field('subject', l('Subject', 'الموضوع'), 200),
            field('message', l('Message', 'الرسالة'), 5000, multiline: true),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: OutlinedButton.icon(
                onPressed: busy ? null : _pick,
                icon: const Icon(Icons.attach_file),
                label: Text(
                  l(
                    'Attach a screenshot (optional)',
                    'أرفق لقطة شاشة (اختياري)',
                  ),
                ),
              ),
            ),
            Text(
              l(
                'PNG, JPEG or WebP under 5 MB. Hide personal information before uploading.',
                'PNG أو JPEG أو WebP بحجم أقل من 5 ميغابايت. احجب المعلومات الشخصية قبل الرفع.',
              ),
            ),
            if (_attachment case final attachment?)
              Row(
                spacing: 8,
                children: [
                  Expanded(child: Text(attachment.name)),
                  IconButton(
                    onPressed: busy
                        ? null
                        : () => setState(() => _attachment = null),
                    icon: const Icon(Icons.close),
                    tooltip: l('Remove screenshot', 'أزل لقطة الشاشة'),
                  ),
                ],
              ),
            if (_error case final error?)
              Semantics(
                liveRegion: true,
                child: Text(
                  _errorMessage(context, error),
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: FilledButton(
                onPressed: busy ? null : _submit,
                child: Text(
                  _sending
                      ? l('Sending…', 'جارٍ الإرسال…')
                      : l('Send ticket', 'أرسل التذكرة'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
