import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../auth/presentation/controllers/auth_state.dart';
import '../../data/models/chat_channel_model.dart';
import '../../data/models/chat_message_model.dart';
import '../../data/repositories/chat_repository.dart';

final chatRepositoryProvider = Provider<IChatRepository>((ref) {
  final client = ref.watch(apiClientProvider);
  return ChatRepository(apiClient: client);
});

class ChatState {
  final bool isLoading;
  final bool isSending;
  final bool isLiveConnected;
  final List<ChatChannelModel> channels;
  final ChatChannelModel? activeChannel;
  final List<ChatMessageModel> messages;
  final String? errorMessage;

  const ChatState({
    this.isLoading = true,
    this.isSending = false,
    this.isLiveConnected = false,
    this.channels = const [],
    this.activeChannel,
    this.messages = const [],
    this.errorMessage,
  });

  ChatState copyWith({
    bool? isLoading,
    bool? isSending,
    bool? isLiveConnected,
    List<ChatChannelModel>? channels,
    ChatChannelModel? activeChannel,
    List<ChatMessageModel>? messages,
    String? errorMessage,
  }) {
    return ChatState(
      isLoading: isLoading ?? this.isLoading,
      isSending: isSending ?? this.isSending,
      isLiveConnected: isLiveConnected ?? this.isLiveConnected,
      channels: channels ?? this.channels,
      activeChannel: activeChannel ?? this.activeChannel,
      messages: messages ?? this.messages,
      errorMessage: errorMessage,
    );
  }
}

class ProjectChatNotifier extends Notifier<ChatState> {
  final int projectId;
  StreamSubscription<ChatStreamEvent>? _streamSub;
  CancelToken? _sseCancelToken;
  Timer? _syncTimer;

  ProjectChatNotifier(this.projectId);

  @override
  ChatState build() {
    ref.onDispose(() {
      _teardownRealtime();
    });
    Future.microtask(() => loadChannelsAndMessages());
    return const ChatState(isLoading: true);
  }

  void _teardownRealtime() {
    _streamSub?.cancel();
    _streamSub = null;
    _sseCancelToken?.cancel();
    _sseCancelToken = null;
    _syncTimer?.cancel();
    _syncTimer = null;
  }

  void _startRealtime(int channelId) {
    _teardownRealtime();
    final repo = ref.read(chatRepositoryProvider);
    if (repo is! ChatRepository) return;

    _sseCancelToken = CancelToken();
    try {
      _streamSub = repo
          .subscribeChannelStream(channelId, cancelToken: _sseCancelToken)
          .listen(
            (event) {
              if (event.event == 'connected') {
                state = state.copyWith(isLiveConnected: true);
              } else if (event.event == 'chat_message' && event.data is Map) {
                final incoming = ChatMessageModel.fromJson(
                  Map<String, dynamic>.from(event.data as Map),
                );
                if (!state.messages.any((m) => m.id == incoming.id)) {
                  state = state.copyWith(
                    isLiveConnected: true,
                    messages: [...state.messages, incoming],
                  );
                }
              } else if (event.event == 'message_deleted' &&
                  event.data is Map) {
                final deletedId = int.tryParse(
                  (event.data['id'] ?? '').toString(),
                );
                if (deletedId != null) {
                  state = state.copyWith(
                    messages: state.messages
                        .where((m) => m.id != deletedId)
                        .toList(),
                  );
                }
              }
            },
            onError: (_) {
              state = state.copyWith(isLiveConnected: false);
            },
            onDone: () {
              state = state.copyWith(isLiveConnected: false);
            },
            cancelOnError: true,
          );
    } catch (_) {
      state = state.copyWith(isLiveConnected: false);
    }

    // Fallback lightweight refresh if SSE drops on restricted platforms
    _syncTimer = Timer.periodic(const Duration(seconds: 6), (_) async {
      if (state.isLiveConnected) return;
      try {
        final latest = await repo.getChannelMessages(channelId);
        if (latest.length != state.messages.length ||
            (latest.isNotEmpty &&
                state.messages.isNotEmpty &&
                latest.last.id != state.messages.last.id)) {
          state = state.copyWith(messages: latest);
        }
      } catch (_) {}
    });
  }

  Future<void> loadChannelsAndMessages() async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final repo = ref.read(chatRepositoryProvider);
      final channels = await repo.getProjectChannels(projectId);

      ChatChannelModel? targetChannel = state.activeChannel;
      if (targetChannel == null && channels.isNotEmpty) {
        targetChannel = channels.first;
      }

      List<ChatMessageModel> messages = [];
      if (targetChannel != null) {
        messages = await repo.getChannelMessages(targetChannel.id);
        _startRealtime(targetChannel.id);
      }

      state = state.copyWith(
        isLoading: false,
        channels: channels,
        activeChannel: targetChannel,
        messages: messages,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  Future<void> selectChannel(ChatChannelModel channel) async {
    if (state.activeChannel?.id == channel.id) return;
    state = state.copyWith(
      activeChannel: channel,
      isLoading: true,
      isLiveConnected: false,
    );
    try {
      final repo = ref.read(chatRepositoryProvider);
      final messages = await repo.getChannelMessages(channel.id);
      state = state.copyWith(isLoading: false, messages: messages);
      _startRealtime(channel.id);
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  Future<bool> createChannel(String name, {String icon = '#'}) async {
    try {
      final repo = ref.read(chatRepositoryProvider);
      final created = await repo.createChannel(projectId, name, icon: icon);
      final updatedChannels = [...state.channels, created];
      state = state.copyWith(
        channels: updatedChannels,
        activeChannel: created,
        messages: [],
      );
      _startRealtime(created.id);
      return true;
    } catch (e) {
      state = state.copyWith(errorMessage: e.toString());
      return false;
    }
  }

  Future<bool> sendMessage(String text) async {
    final active = state.activeChannel;
    if (active == null || text.trim().isEmpty) return false;

    state = state.copyWith(isSending: true);
    try {
      final repo = ref.read(chatRepositoryProvider);
      final sent = await repo.sendMessage(active.id, text.trim());
      final alreadyPresent = state.messages.any((m) => m.id == sent.id);
      state = state.copyWith(
        isSending: false,
        messages: alreadyPresent ? state.messages : [...state.messages, sent],
      );
      return true;
    } catch (e) {
      state = state.copyWith(isSending: false, errorMessage: e.toString());
      return false;
    }
  }

  Future<bool> deleteMessage(int messageId) async {
    try {
      final repo = ref.read(chatRepositoryProvider);
      await repo.deleteMessage(messageId);
      state = state.copyWith(
        messages: state.messages.where((m) => m.id != messageId).toList(),
      );
      return true;
    } catch (e) {
      state = state.copyWith(errorMessage: e.toString());
      return false;
    }
  }
}

final projectChatNotifierProvider =
    NotifierProvider.autoDispose.family<ProjectChatNotifier, ChatState, int>(
  (arg) => ProjectChatNotifier(arg),
);
