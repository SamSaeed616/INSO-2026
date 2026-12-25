part of 'ai_panel.dart';

extension _AiPanelBody on _AiPanelState {
  List<Widget> _body(
    BuildContext context,
    AiState chat,
    AiScreenContext screen,
    AiController controller,
    bool canAttach,
  ) => [
    SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsetsDirectional.symmetric(horizontal: 10),
        children: [
          Center(
            child: Chip(
              label: Text(
                screen.pageTitle ?? screen.route,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Tooltip(
            message: aiText(
              context,
              'Sensitive widgets are masked. Check the preview before sending.',
              'تُحجب العناصر الحساسة. راجع المعاينة قبل الإرسال.',
            ),
            child: Center(
              child: FilterChip(
                selected: _image?.screen == true,
                onSelected: canAttach ? (_) => _attach(true) : null,
                label: Text(aiText(context, 'Snapshot', 'لقطة')),
                avatar: const Icon(Icons.shield_outlined, size: 16),
              ),
            ),
          ),
          if (_image case final image?) ...[
            const SizedBox(width: 6),
            InkWell(
              onTap: () => showDialog<void>(
                context: context,
                builder: (_) => Dialog(
                  child: InteractiveViewer(child: Image.memory(image.bytes)),
                ),
              ),
              child: Image.memory(image.bytes, width: 46, fit: BoxFit.contain),
            ),
            IconButton(
              tooltip: aiText(context, 'Remove image', 'إزالة الصورة'),
              icon: const Icon(Icons.delete_outline),
              onPressed: _clearImage,
            ),
          ],
        ],
      ),
    ),
    Expanded(
      child: ListView(
        controller: _scroll,
        padding: const EdgeInsetsDirectional.symmetric(horizontal: 8),
        children: [
          if (chat.messages.isEmpty)
            Padding(
              padding: const EdgeInsetsDirectional.all(16),
              child: Text(
                aiText(
                  context,
                  'Ask a question, check your reasoning, or request one hint.',
                  'اطرح سؤالاً أو تحقق من خطواتك أو اطلب تلميحاً واحداً.',
                ),
              ),
            ),
          for (final message in chat.messages)
            AiBubble(message: message, controller: controller),
        ],
      ),
    ),
    if (_notice ?? chat.notice case final message?)
      Padding(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: 12,
          vertical: 4,
        ),
        child: Text(
          aiNotice(context, message),
          style: TextStyle(color: Theme.of(context).colorScheme.error),
        ),
      ),
    SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsetsDirectional.symmetric(horizontal: 8),
        children: [
          ActionChip(
            label: Text(aiText(context, 'One hint', 'تلميح واحد')),
            onPressed: chat.busy
                ? null
                : () => _send(
                    aiText(
                      context,
                      'Give one small hint for this screen.',
                      'أعطني تلميحاً واحداً لهذه الشاشة.',
                    ),
                  ),
          ),
          const SizedBox(width: 6),
          ActionChip(
            label: Text(
              screen.route.contains('lab')
                  ? aiText(context, 'Check units', 'تحقق من الوحدات')
                  : aiText(context, 'Explain concept', 'اشرح المفهوم'),
            ),
            onPressed: chat.busy
                ? null
                : () => _send(
                    screen.route.contains('lab')
                        ? aiText(
                            context,
                            'How can I check the units in this lab?',
                            'كيف أتحقق من الوحدات في هذا المختبر؟',
                          )
                        : aiText(
                            context,
                            'Help me understand the main concept.',
                            'ساعدني في فهم المفهوم الرئيسي.',
                          ),
                  ),
          ),
        ],
      ),
    ),
    Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(4, 0, 8, 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          IconButton(
            tooltip: aiText(context, 'Attach image', 'إرفاق صورة'),
            icon: const Icon(Icons.attach_file),
            onPressed: canAttach ? () => _attach(false) : null,
          ),
          Expanded(
            child: Focus(
              onKeyEvent: (_, event) {
                if (event is KeyDownEvent &&
                    event.logicalKey == LogicalKeyboardKey.enter &&
                    !HardwareKeyboard.instance.isShiftPressed &&
                    _text.value.composing.isCollapsed) {
                  _send();
                  return KeyEventResult.handled;
                }
                return KeyEventResult.ignored;
              },
              child: TextField(
                controller: _text,
                minLines: 1,
                maxLines: 4,
                maxLength: 4000,
                decoration: InputDecoration(
                  counterText: '',
                  hintText: aiText(
                    context,
                    'Ask the assistant…',
                    'اسأل المساعد…',
                  ),
                ),
              ),
            ),
          ),
          if (chat.remaining case final remaining?)
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 6, bottom: 6),
              child: Tooltip(
                message: aiText(
                  context,
                  'Messages remaining today',
                  'الرسائل المتبقية اليوم',
                ),
                child: Text('$remaining'),
              ),
            ),
          IconButton(
            tooltip: chat.busy
                ? aiText(context, 'Stop', 'إيقاف')
                : aiText(context, 'Send', 'إرسال'),
            onPressed: chat.busy ? controller.stop : _send,
            icon: Icon(chat.busy ? Icons.stop_circle_outlined : Icons.send),
          ),
        ],
      ),
    ),
  ];
}
