typedef AiMessage = ({String role, String text, String? id, String? feedback});
typedef AiThread = ({String id, String title});

class AiState {
  const AiState({
    this.id,
    this.messages = const [],
    this.threads = const [],
    this.remaining,
    this.vision = false,
    this.busy = false,
    this.notice,
  });
  final String? id, notice;
  final List<AiMessage> messages;
  final List<AiThread> threads;
  final int? remaining;
  final bool vision, busy;

  AiState copy({
    String? id,
    List<AiMessage>? messages,
    List<AiThread>? threads,
    int? remaining,
    bool? vision,
    bool? busy,
    String? notice,
  }) => AiState(
    id: id ?? this.id,
    messages: messages ?? this.messages,
    threads: threads ?? this.threads,
    remaining: remaining ?? this.remaining,
    vision: vision ?? this.vision,
    busy: busy ?? this.busy,
    notice: notice,
  );
}
