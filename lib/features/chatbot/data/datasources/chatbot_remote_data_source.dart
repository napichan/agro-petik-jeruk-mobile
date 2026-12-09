import 'dart:math';

import '../../../../core/network/api_client.dart';
import '../../domain/entities/chat_message.dart';
import '../../domain/entities/quick_reply.dart';
import '../models/chat_message_model.dart';
import 'chatbot_data_source.dart';

/// Sumber data asisten kebun dari backend.
///
/// Satu session key dipakai selama aplikasi berjalan agar backend dapat
/// mengingat beberapa pesan terakhir dalam percakapan.
class ChatbotRemoteDataSource implements ChatbotDataSource {
  ChatbotRemoteDataSource();

  static final String _sessionKey = _createSessionKey();

  Map<String, dynamic>? _welcomeData;

  static String _createSessionKey() {
    final random = Random.secure();
    final suffix = List.generate(
      16,
      (_) => random.nextInt(16).toRadixString(16),
    ).join();
    return 'mobile-${DateTime.now().millisecondsSinceEpoch}-$suffix';
  }

  @override
  Future<ChatMessageModel> getWelcomeMessage({required String userName}) async {
    final data = await _fetchWelcome(userName);
    final text = (data['text'] as String? ?? '').trim();

    if (text.isEmpty) {
      throw ApiException('Pesan pembuka asisten tidak tersedia.');
    }

    return ChatMessageModel(
      id: 'welcome-${DateTime.now().microsecondsSinceEpoch}',
      sender: ChatSender.bot,
      type: ChatMessageType.text,
      text: text,
      sentAt: DateTime.now(),
    );
  }

  @override
  Future<QuickReplySet> getQuickReplies() async {
    final data = _welcomeData ?? await _fetchWelcome('');
    final quickReplies = data['quickReplies'];

    if (quickReplies is! Map<String, dynamic>) {
      return QuickReplySet.empty;
    }

    return QuickReplySet(
      welcome: _parseQuickReplies(quickReplies['welcome']),
      input: _parseQuickReplies(quickReplies['input']),
    );
  }

  @override
  Future<ChatReplyModel> sendMessage(String message) async {
    final response = await ApiClient.instance.postJson(
      '/api/chatbot/messages',
      body: {'message': message, 'sessionKey': _sessionKey},
    );

    final data = response['data'];
    if (data is! Map<String, dynamic>) {
      throw ApiException('Respons asisten tidak dikenali.');
    }

    final reply = data['reply'];
    if (reply is! Map<String, dynamic>) {
      throw ApiException('Balasan asisten tidak dikenali.');
    }

    final text = (reply['text'] as String? ?? '').trim();
    if (text.isEmpty) {
      throw ApiException('Asisten mengirim balasan kosong.');
    }

    return ChatReplyModel(
      messages: [
        ChatMessageModel(
          id:
              reply['id'] as String? ??
              'bot-${DateTime.now().microsecondsSinceEpoch}',
          sender: ChatSender.bot,
          type: ChatMessageType.text,
          text: text,
          sentAt:
              DateTime.tryParse(reply['sentAt'] as String? ?? '') ??
              DateTime.now(),
        ),
      ],
      quickReplies: _parseQuickReplies(data['quickReplies']),
    );
  }

  Future<Map<String, dynamic>> _fetchWelcome(String userName) async {
    final name = userName.trim();
    final query = name.isEmpty ? '' : '?name=${Uri.encodeQueryComponent(name)}';
    final response = await ApiClient.instance.getJson(
      '/api/chatbot/welcome$query',
    );

    final data = response['data'];
    if (data is! Map<String, dynamic>) {
      throw ApiException('Respons pembuka asisten tidak dikenali.');
    }

    _welcomeData = data;
    return data;
  }

  List<QuickReply> _parseQuickReplies(dynamic raw) {
    if (raw is! List) return const [];

    return raw
        .whereType<Map<String, dynamic>>()
        .map(
          (item) => QuickReply(
            id: item['id']?.toString() ?? '',
            label: item['label']?.toString() ?? '',
            prompt: item['prompt']?.toString() ?? '',
            icon: switch (item['icon']) {
              'orange' => QuickReplyIcon.orange,
              'sun' => QuickReplyIcon.sun,
              _ => QuickReplyIcon.none,
            },
          ),
        )
        .where((reply) => reply.label.isNotEmpty && reply.prompt.isNotEmpty)
        .toList(growable: false);
  }
}
