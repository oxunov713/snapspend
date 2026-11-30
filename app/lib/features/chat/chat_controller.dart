import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/api/api_exception.dart';
import '../ai/ai_repository.dart';
import '../auth/auth_controller.dart';
import '../settings/locale_controller.dart';

part 'chat_controller.g.dart';

class ToolUse {
  const ToolUse({required this.name, required this.count, this.from, this.to});

  final String name;
  final int count;
  final DateTime? from;
  final DateTime? to;
}

class ChatMessage {
  const ChatMessage({
    required this.fromUser,
    required this.text,
    this.tools = const [],
    this.streaming = false,
    this.error,
  });

  final bool fromUser;
  final String text;
  final List<ToolUse> tools;
  final bool streaming;
  final ApiException? error;

  ChatMessage copyWith({String? text, List<ToolUse>? tools, bool? streaming, ApiException? error}) => ChatMessage(
        fromUser: fromUser,
        text: text ?? this.text,
        tools: tools ?? this.tools,
        streaming: streaming ?? this.streaming,
        error: error ?? this.error,
      );
}

/// The conversation. keepAlive so it survives switching tabs.
@Riverpod(keepAlive: true)
class ChatController extends _$ChatController {
  @override
  List<ChatMessage> build() {
    // a new account on the same phone must not see the previous conversation
    ref.listen(authProvider, (_, next) {
      if (next.value == null) state = const [];
    });
    return const [];
  }

  bool get busy => state.isNotEmpty && state.last.streaming;

  Future<void> send(String text) async {
    text = text.trim();
    if (text.isEmpty || busy) return;

    // the server gets the whole conversation each time (it keeps no chat history),
    // minus answers that failed
    final history = [
      for (final m in state)
        if (m.error == null && m.text.isNotEmpty) {'role': m.fromUser ? 'user' : 'assistant', 'text': m.text},
      {'role': 'user', 'text': text},
    ];
    final recent = history.length > 20 ? history.sublist(history.length - 20) : history;

    state = [
      ...state,
      ChatMessage(fromUser: true, text: text),
      const ChatMessage(fromUser: false, text: '', streaming: true),
    ];

    try {
      final events = ref.read(aiRepositoryProvider).chat(recent, ref.read(aiLanguageProvider));
      await for (final ev in events) {
        if (!ref.mounted) return;
        switch (ev.event) {
          case 'delta':
            _updateLast((m) => m.copyWith(text: m.text + (ev.data['text'] as String? ?? '')));
          case 'tool':
            final tool = ToolUse(
              name: ev.data['name'] as String? ?? '',
              count: ev.data['expense_count'] as int? ?? 0,
              from: DateTime.tryParse(ev.data['from'] as String? ?? ''),
              to: DateTime.tryParse(ev.data['to'] as String? ?? ''),
            );
            _updateLast((m) => m.copyWith(tools: [...m.tools, tool]));
          case 'error':
            _updateLast((m) => m.copyWith(
                  error: ApiException(ev.data['code'] as String? ?? 'ai_failed', ev.data['message'] as String? ?? ''),
                ));
        }
      }
    } on ApiException catch (e) {
      if (ref.mounted) _updateLast((m) => m.copyWith(error: e));
    } catch (_) {
      if (ref.mounted) _updateLast((m) => m.copyWith(error: const ApiException('network', '')));
    } finally {
      if (ref.mounted) _updateLast((m) => m.copyWith(streaming: false));
    }
  }

  void clear() {
    if (!busy) state = const [];
  }

  void _updateLast(ChatMessage Function(ChatMessage) change) {
    state = [...state.sublist(0, state.length - 1), change(state.last)];
  }
}
