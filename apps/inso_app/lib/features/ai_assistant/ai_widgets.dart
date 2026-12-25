import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/widgets/smart_math_text.dart';
import 'ai_capture.dart';
import 'ai_controller.dart';

String aiText(BuildContext context, String en, String ar) =>
    Localizations.localeOf(context).languageCode == 'ar' ? ar : en;

typedef AiAttachment = ({Uint8List bytes, String mime, bool screen});

Future<AiAttachment?> chooseAiImage() async {
  const types = XTypeGroup(
    label: 'Images',
    extensions: ['png', 'jpg', 'jpeg'],
    mimeTypes: ['image/png', 'image/jpeg'],
    uniformTypeIdentifiers: ['public.png', 'public.jpeg'],
  );
  final file = await openFile(acceptedTypeGroups: [types]);
  if (file == null) return null;
  if (await file.length() >= aiImageByteLimit) throw const FormatException();
  final bytes = await file.readAsBytes();
  final png =
      bytes.length >= 8 &&
      bytes[0] == 137 &&
      bytes[1] == 80 &&
      bytes[2] == 78 &&
      bytes[3] == 71;
  final jpeg =
      bytes.length >= 3 &&
      bytes[0] == 255 &&
      bytes[1] == 216 &&
      bytes[2] == 255;
  if (!png && !jpeg) throw const FormatException();
  return (bytes: bytes, mime: png ? 'image/png' : 'image/jpeg', screen: false);
}

class AiOrb extends StatelessWidget {
  const AiOrb({super.key, this.size = 56});
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          center: const AlignmentDirectional(-.36, -.42),
          radius: .94,
          colors: [
            colors.primaryContainer,
            colors.primary,
            colors.tertiary,
            colors.shadow,
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: colors.primary.withValues(alpha: .52),
            blurRadius: 18,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Icon(
        Icons.auto_awesome,
        color: colors.onPrimary,
        size: size * .47,
      ),
    );
  }
}

class AiBubble extends StatelessWidget {
  const AiBubble({super.key, required this.message, required this.controller});
  final AiMessage message;
  final AiController controller;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final assistant = message.role == 'assistant';
    final code = RegExp(
      r'```[^\n]*\n([\s\S]*?)```',
    ).allMatches(message.text).map((part) => part[1]!).join('\n');
    return Align(
      alignment: assistant
          ? AlignmentDirectional.centerStart
          : AlignmentDirectional.centerEnd,
      child: Card(
        color: assistant
            ? colors.surfaceContainerHigh
            : colors.primaryContainer,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(12, 8, 12, 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SelectionArea(child: SmartMathText(message.text)),
              if (assistant)
                Wrap(
                  children: [
                    IconButton(
                      tooltip: aiText(context, 'Copy code', 'نسخ الشفرة'),
                      icon: const Icon(Icons.code),
                      onPressed: code.isEmpty
                          ? null
                          : () => Clipboard.setData(ClipboardData(text: code)),
                    ),
                    for (final rating in ['up', 'down'])
                      IconButton(
                        tooltip: rating == 'up'
                            ? aiText(context, 'Helpful', 'مفيد')
                            : aiText(context, 'Not helpful', 'غير مفيد'),
                        isSelected: message.feedback == rating,
                        selectedIcon: Icon(
                          rating == 'up' ? Icons.thumb_up : Icons.thumb_down,
                        ),
                        icon: Icon(
                          rating == 'up'
                              ? Icons.thumb_up_outlined
                              : Icons.thumb_down_outlined,
                        ),
                        onPressed: message.id == null
                            ? null
                            : () => controller.feedback(message.id!, rating),
                      ),
                    IconButton(
                      tooltip: aiText(
                        context,
                        'Save to Notes',
                        'حفظ في الملاحظات',
                      ),
                      icon: const Icon(Icons.note_add_outlined),
                      onPressed: () async {
                        final messenger = ScaffoldMessenger.maybeOf(context);
                        final success = aiText(
                          context,
                          'Saved to local Notes',
                          'تم الحفظ في الملاحظات المحلية',
                        );
                        final failure = aiText(
                          context,
                          'Could not save note',
                          'تعذر حفظ الملاحظة',
                        );
                        try {
                          await controller.saveNote(message);
                          messenger?.showSnackBar(
                            SnackBar(content: Text(success)),
                          );
                        } catch (_) {
                          messenger?.showSnackBar(
                            SnackBar(content: Text(failure)),
                          );
                        }
                      },
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

String aiNotice(BuildContext context, String code) => switch (code) {
  'AI_NOT_CONFIGURED' => aiText(
    context,
    'AI is not configured yet.',
    'لم يتم إعداد الذكاء الاصطناعي بعد.',
  ),
  'AI_DAILY_QUOTA' => aiText(
    context,
    'You have reached today’s allowance.',
    'بلغت الحد اليومي للرسائل.',
  ),
  'AI_VISION_FORBIDDEN' => aiText(
    context,
    'Images are not available for this screen or plan.',
    'الصور غير متاحة لهذه الشاشة أو الخطة.',
  ),
  'CAPTURE_UNAVAILABLE' => aiText(
    context,
    'Snapshot unavailable. Only screen details will be sent.',
    'اللقطة غير متاحة؛ ستُرسل تفاصيل الشاشة فقط.',
  ),
  'INVALID_IMAGE' => aiText(
    context,
    'Choose a PNG or JPEG under 350 KB.',
    'اختر صورة PNG أو JPEG أصغر من ٣٥٠ كيلوبايت.',
  ),
  'UNAUTHENTICATED' => aiText(
    context,
    'Sign in to use the assistant.',
    'سجّل الدخول لاستخدام المساعد.',
  ),
  _ => aiText(
    context,
    'The assistant is temporarily unavailable.',
    'المساعد غير متاح مؤقتاً.',
  ),
};
