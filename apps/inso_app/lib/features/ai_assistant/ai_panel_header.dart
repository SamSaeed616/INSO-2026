part of 'ai_panel.dart';

extension _AiPanelHeader on _AiPanelState {
  List<Widget> _header(
    BuildContext context,
    AiState chat,
    AiController controller,
  ) => [
    Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(10, 6, 4, 0),
      child: Row(
        children: [
          const AiOrb(size: 30),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              aiText(context, 'Socratic tutor', 'المعلّم السقراطي'),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          IconButton(
            tooltip: aiText(context, 'New chat', 'محادثة جديدة'),
            icon: const Icon(Icons.add),
            onPressed: () {
              _newChat();
            },
          ),
          IconButton(
            tooltip: aiText(context, 'History', 'السجل'),
            icon: const Icon(Icons.history),
            onPressed: () {
              _setHistory(!_history);
              if (_history) controller.refresh();
            },
          ),
          if (MediaQuery.sizeOf(context).width >= 640)
            IconButton(
              tooltip: aiText(context, 'Toggle width', 'تغيير العرض'),
              icon: Icon(
                widget.wide ? Icons.close_fullscreen : Icons.open_in_full,
              ),
              onPressed: widget.expand,
            ),
          IconButton(
            tooltip: aiText(context, 'Close', 'إغلاق'),
            icon: const Icon(Icons.close),
            onPressed: widget.close,
          ),
        ],
      ),
    ),
    const Divider(height: 1),
    if (_history)
      Expanded(
        child: chat.threads.isEmpty
            ? Center(
                child: Text(
                  aiText(
                    context,
                    'No saved conversations',
                    'لا توجد محادثات محفوظة',
                  ),
                ),
              )
            : ListView(
                children: [
                  for (final item in chat.threads)
                    ListTile(
                      title: Text(
                        item.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      onTap: () {
                        controller.load(item.id);
                        _setHistory(false);
                      },
                      trailing: IconButton(
                        tooltip: aiText(context, 'Delete', 'حذف'),
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => _remove(item.id),
                      ),
                    ),
                ],
              ),
      ),
  ];
}
