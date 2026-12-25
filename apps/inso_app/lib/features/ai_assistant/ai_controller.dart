import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_db.dart';
import '../../core/network/api_client.dart';
import '../../features/auth/auth.dart';
import 'ai_context.dart';
import 'ai_stream_native.dart'
    if (dart.library.js_interop) 'ai_stream_web.dart';

import 'ai_state.dart';

export 'ai_state.dart';

final aiProvider = NotifierProvider<AiController, AiState>(AiController.new);

class AiController extends Notifier<AiState> {
  CancelToken? _cancel;
  int _epoch = 0;
  String? _owner;
  Dio get _dio => ref.read(apiProvider);

  @override
  AiState build() {
    _owner = ref.watch(
      authProvider.select((auth) => auth.valueOrNull?.user.id),
    );
    ref.onDispose(() {
      _epoch++;
      _cancel?.cancel();
      _cancel = null;
    });
    return const AiState();
  }

  Future<void> refresh() async {
    if (_owner == null) return;
    final epoch = _epoch;
    try {
      final result = (await _dio.get<Map<String, dynamic>>(
        '/api/ai/conversations',
      )).data!;
      if (epoch != _epoch) return;
      final rows = (result['conversations'] as List)
          .cast<Map<String, dynamic>>();
      state = state.copy(
        threads: [
          for (final row in rows)
            (id: row['id'] as String, title: row['title'] as String),
        ],
        remaining: result['remaining'] as int?,
        vision: result['visionEnabled'] == true,
        notice: state.notice,
      );
    } catch (_) {
      if (epoch == _epoch && !state.busy) {
        state = state.copy(notice: 'AI_UNAVAILABLE');
      }
    }
  }

  void newChat() {
    _cancel?.cancel();
    _cancel = null;
    _epoch++;
    state = AiState(
      threads: state.threads,
      vision: state.vision,
      remaining: state.remaining,
    );
  }

  Future<void> load(String id) async {
    newChat();
    final epoch = _epoch;
    state = state.copy(busy: true);
    try {
      final result = (await _dio.get<Map<String, dynamic>>(
        '/api/ai/conversations/$id',
      )).data!;
      if (epoch != _epoch) return;
      final rows = (result['messages'] as List).cast<Map<String, dynamic>>();
      state = state.copy(
        id: id,
        busy: false,
        messages: [
          for (final row in rows)
            (
              role: row['role'] as String,
              text: row['content'] as String,
              id: row['id'] as String,
              feedback: row['feedback'] as String?,
            ),
        ],
      );
    } catch (_) {
      if (epoch == _epoch) {
        state = state.copy(busy: false, notice: 'AI_UNAVAILABLE');
      }
    }
  }

  Future<void> delete(String id) async {
    final epoch = _epoch;
    try {
      await _dio.delete<void>('/api/ai/conversations/$id');
      if (epoch != _epoch) return;
      if (state.id == id) newChat();
      await refresh();
    } catch (_) {
      if (epoch == _epoch) state = state.copy(notice: 'AI_UNAVAILABLE');
    }
  }

  Future<void> feedback(String id, String rating) async {
    final epoch = _epoch;
    try {
      await _dio.post<void>(
        '/api/ai/messages/$id/feedback',
        data: {'feedback': rating},
      );
      if (epoch == _epoch) {
        state = state.copy(
          messages: [
            for (final message in state.messages)
              message.id == id
                  ? (
                      role: message.role,
                      text: message.text,
                      id: id,
                      feedback: rating,
                    )
                  : message,
          ],
        );
      }
    } catch (_) {
      if (epoch == _epoch) state = state.copy(notice: 'AI_UNAVAILABLE');
    }
  }

  Future<void> saveNote(AiMessage message) async {
    final owner = _owner;
    if (owner == null) return;
    final now = DateTime.now().toUtc();
    await ref
        .read(appDbProvider)
        .put(
          account: owner,
          collection: OfflineCollection.drafts,
          key: 'note:${message.id ?? now.microsecondsSinceEpoch}',
          payload: {
            'title': 'AI',
            'body': message.text,
            'createdAt': now.toIso8601String(),
          },
        );
  }

  void stop() => _cancel?.cancel('Stopped by learner');

  Future<void> send(String text, {Uint8List? bytes, String? mime}) async {
    if (_owner == null || state.busy || text.trim().isEmpty) return;
    final context = ref.read(aiContextProvider);
    final cancel = _cancel = CancelToken();
    final epoch = _epoch;
    final dialog = <AiMessage>[
      ...state.messages,
      (role: 'user', text: text, id: null, feedback: null),
    ];
    final body = <String, Object>{
      'message': text,
      'context': context.toJson(),
      if (state.id != null) 'conversationId': state.id!,
      if (bytes != null &&
          mime != null &&
          state.vision &&
          context.imageAllowed) ...{
        'image': {'mime': mime, 'data': base64Encode(bytes)},
        'visionConsent': true,
      },
    };
    state = state.copy(busy: true, messages: dialog);
    var event = '';
    var response = '';
    String? responseId;
    try {
      final lines = const Utf8Decoder()
          .bind(aiStream(_dio, body, cancel))
          .transform(const LineSplitter());
      await for (final line in lines) {
        if (epoch != _epoch || cancel.isCancelled) break;
        if (line.startsWith('event:')) event = line.substring(6).trim();
        if (!line.startsWith('data:')) continue;
        final data = jsonDecode(line.substring(5)) as Map<String, dynamic>;
        switch (event) {
          case 'meta':
            state = state.copy(
              id: data['conversationId'] as String,
              remaining: data['remaining'] as int,
            );
          case 'delta':
            response += data['text'] as String;
            state = state.copy(
              messages: [
                ...dialog,
                (role: 'assistant', text: response, id: null, feedback: null),
              ],
            );
          case 'done':
            responseId = data['messageId'] as String?;
          case 'notice':
          case 'error':
            state = state.copy(notice: data['code'] as String?);
        }
      }
      if (epoch == _epoch && response.isNotEmpty) {
        state = state.copy(
          messages: [
            ...dialog,
            (role: 'assistant', text: response, id: responseId, feedback: null),
          ],
          notice: state.notice,
        );
      }
    } catch (error) {
      if (epoch == _epoch && !cancel.isCancelled) {
        final payload = error is DioException ? error.response?.data : null;
        final code = payload is Map ? payload['code'] : null;
        state = state.copy(notice: code is String ? code : 'AI_UNAVAILABLE');
      }
    } finally {
      if (epoch == _epoch) {
        _cancel = null;
        state = state.copy(busy: false, notice: state.notice);
        if (state.id != null) unawaited(refresh());
      }
    }
  }
}
