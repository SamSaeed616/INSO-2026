import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'ai_capture.dart';
import 'ai_context.dart';
import 'ai_controller.dart';
import 'ai_widgets.dart';

part 'ai_panel_body.dart';
part 'ai_panel_header.dart';

class AiPanel extends ConsumerStatefulWidget {
  const AiPanel({
    super.key,
    required this.close,
    required this.expand,
    required this.wide,
  });
  final VoidCallback close, expand;
  final bool wide;
  @override
  ConsumerState<AiPanel> createState() => _AiPanelState();
}

class _AiPanelState extends ConsumerState<AiPanel> {
  final _text = TextEditingController();
  final _scroll = ScrollController();
  bool _history = false, _consent = false, _capturing = false;
  AiAttachment? _image;
  String? _notice;

  @override
  void dispose() {
    _text.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _send([String? preset]) {
    final text = (preset ?? _text.text).trim();
    final state = ref.read(aiProvider);
    if (text.isEmpty || state.busy || _capturing) return;
    final image = _image;
    _text.clear();
    setState(() {
      _image = null;
      _notice = null;
    });
    ref
        .read(aiProvider.notifier)
        .send(text, bytes: image?.bytes, mime: image?.mime);
  }

  Future<void> _attach(bool capture) async {
    if (_capturing) return;
    if (capture && _image?.screen == true) {
      setState(() => _image = null);
      return;
    }
    final screen = ref.read(aiContextProvider);
    if (!_consent) {
      _consent =
          await showDialog<bool>(
            context: context,
            builder: (context) => AlertDialog(
              title: Text(
                aiText(
                  context,
                  'Share images with AI?',
                  'مشاركة الصور مع المساعد؟',
                ),
              ),
              content: Text(
                aiText(
                  context,
                  'An attached image is sent to the AI provider only when you send a message. Review the preview first. Do not include private information.',
                  'تُرسل الصورة إلى مزوّد المساعد فقط عند إرسال الرسالة. راجع المعاينة ولا تُضمّن معلومات خاصة.',
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: Text(aiText(context, 'Cancel', 'إلغاء')),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: Text(
                    aiText(
                      context,
                      'Allow for this panel',
                      'السماح لهذه اللوحة',
                    ),
                  ),
                ),
              ],
            ),
          ) ??
          false;
      if (!mounted || !_consent) return;
    }
    setState(() {
      _capturing = true;
      _notice = null;
    });
    try {
      AiAttachment? image;
      if (capture) {
        final bytes = await captureAiScreen();
        if (bytes != null) {
          image = (bytes: bytes, mime: 'image/png', screen: true);
        }
      } else {
        image = await chooseAiImage();
      }
      if (!mounted || ref.read(aiContextProvider) != screen) return;
      setState(() {
        _image = image;
        if (capture && image == null) _notice = 'CAPTURE_UNAVAILABLE';
      });
    } catch (_) {
      if (mounted) setState(() => _notice = 'INVALID_IMAGE');
    } finally {
      if (mounted) setState(() => _capturing = false);
    }
  }

  void _remove(String id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          aiText(context, 'Delete this conversation?', 'حذف هذه المحادثة؟'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(aiText(context, 'Cancel', 'إلغاء')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(aiText(context, 'Delete', 'حذف')),
          ),
        ],
      ),
    );
    if (mounted && confirmed == true) {
      await ref.read(aiProvider.notifier).delete(id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final chat = ref.watch(aiProvider);
    final screen = ref.watch(aiContextProvider);
    final canAttach =
        chat.vision && screen.imageAllowed && !chat.busy && !_capturing;
    final controller = ref.read(aiProvider.notifier);
    ref.listen(aiContextProvider, (previous, next) {
      if (previous?.route != next.route) {
        setState(() {
          _image = null;
          _notice = null;
        });
      }
    });
    ref.listen(aiProvider.select((value) => value.messages), (_, _) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _scroll.hasClients) {
          _scroll.jumpTo(_scroll.position.maxScrollExtent);
        }
      });
    });
    return Column(
      children: [
        ..._header(context, chat, controller),
        if (!_history) ..._body(context, chat, screen, controller, canAttach),
      ],
    );
  }

  void _setHistory(bool show) => setState(() => _history = show);

  void _clearImage() => setState(() => _image = null);

  void _newChat() {
    ref.read(aiProvider.notifier).newChat();
    _text.clear();
    setState(() {
      _history = false;
      _image = null;
      _notice = null;
    });
  }
}
