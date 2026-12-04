import 'dart:async';
import 'dart:convert';
import 'package:dio/dio.dart';
import '../../../../core/network/api_client.dart';
import '../models/chat_channel_model.dart';
import '../models/chat_message_model.dart';

class ChatStreamEvent {
  final String event;
  final int? channelId;
  final dynamic data;

  const ChatStreamEvent({
    required this.event,
    this.channelId,
    this.data,
  });
}

abstract class IChatRepository {
  Future<List<ChatChannelModel>> getProjectChannels(int projectId);
  Future<ChatChannelModel> createChannel(
    int projectId,
    String name, {
    String icon = '#',
  });
  Future<List<ChatMessageModel>> getChannelMessages(int channelId, {int limit = 50});
  Future<ChatMessageModel> sendMessage(int channelId, String message);
  Future<void> deleteMessage(int messageId);
}

class ChatRepository implements IChatRepository {
  final ApiClient apiClient;

  ChatRepository({required this.apiClient});

  @override
  Future<List<ChatChannelModel>> getProjectChannels(int projectId) async {
    final response = await apiClient.get('/chat/projects/$projectId/channels');
    final data = response.data;
    if (data is Map<String, dynamic> && data['data'] != null) {
      final list = data['data'] as List;
      return list
          .map((item) => ChatChannelModel.fromJson(Map<String, dynamic>.from(item as Map)))
          .toList();
    }
    return [];
  }

  @override
  Future<ChatChannelModel> createChannel(
    int projectId,
    String name, {
    String icon = '#',
  }) async {
    final response = await apiClient.post(
      '/chat/projects/$projectId/channels',
      data: {'name': name.trim(), 'icon': icon},
    );
    final data = response.data;
    if (data is Map<String, dynamic> && data['data'] != null) {
      return ChatChannelModel.fromJson(Map<String, dynamic>.from(data['data'] as Map));
    }
    throw Exception(data?['message'] ?? 'Failed to create channel');
  }

  @override
  Future<List<ChatMessageModel>> getChannelMessages(int channelId, {int limit = 50}) async {
    final response = await apiClient.get(
      '/chat/channels/$channelId/messages',
      queryParameters: {'limit': limit},
    );
    final data = response.data;
    if (data is Map<String, dynamic> && data['data'] != null) {
      final list = data['data'] as List;
      return list
          .map((item) => ChatMessageModel.fromJson(Map<String, dynamic>.from(item as Map)))
          .toList();
    }
    return [];
  }

  @override
  Future<ChatMessageModel> sendMessage(int channelId, String message) async {
    final response = await apiClient.post(
      '/chat/channels/$channelId/messages',
      data: {'message': message.trim()},
    );
    final data = response.data;
    if (data is Map<String, dynamic> && data['data'] != null) {
      return ChatMessageModel.fromJson(Map<String, dynamic>.from(data['data'] as Map));
    }
    throw Exception('Failed to send message');
  }

  @override
  Future<void> deleteMessage(int messageId) async {
    await apiClient.delete('/chat/messages/$messageId');
  }

  /// Opens a real-time Server-Sent Events stream for a chat channel.
  Stream<ChatStreamEvent> subscribeChannelStream(
    int channelId, {
    CancelToken? cancelToken,
  }) async* {
    final response = await apiClient.dio.get<ResponseBody>(
      '/chat/channels/$channelId/stream',
      cancelToken: cancelToken,
      options: Options(
        responseType: ResponseType.stream,
        headers: const {'Accept': 'text/event-stream'},
        receiveTimeout: const Duration(minutes: 30),
      ),
    );

    final body = response.data;
    if (body == null) return;

    String currentEvent = 'message';
    final lines = body.stream
        .cast<List<int>>()
        .transform(utf8.decoder)
        .transform(const LineSplitter());

    await for (final line in lines) {
      if (line.startsWith('event:')) {
        currentEvent = line.substring(6).trim();
      } else if (line.startsWith('data:')) {
        final payloadStr = line.substring(5).trim();
        if (payloadStr.isEmpty) continue;
        try {
          final parsed = jsonDecode(payloadStr);
          if (parsed is Map<String, dynamic>) {
            yield ChatStreamEvent(
              event: (parsed['event'] as String?) ?? currentEvent,
              channelId: parsed['channelId'] is int
                  ? parsed['channelId'] as int
                  : int.tryParse(parsed['channelId']?.toString() ?? ''),
              data: parsed['data'],
            );
          }
        } catch (_) {}
      } else if (line.isEmpty) {
        currentEvent = 'message';
      }
    }
  }
}
