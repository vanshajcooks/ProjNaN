class ChatMessageModel {
  final int id;
  final int channelId;
  final int senderId;
  final String senderName;
  final String? senderAvatar;
  final String message;
  final String createdAt;
  final String? time;

  const ChatMessageModel({
    required this.id,
    required this.channelId,
    required this.senderId,
    required this.senderName,
    this.senderAvatar,
    required this.message,
    required this.createdAt,
    this.time,
  });

  String get displayTime {
    if (time != null && time!.isNotEmpty) return time!;
    if (createdAt.length >= 16) return createdAt.substring(11, 16);
    return '';
  }

  factory ChatMessageModel.fromJson(Map<String, dynamic> json) {
    final rawChannelId = json['channel_id'] ?? json['channelId'];
    final rawSenderId = json['sender_id'] ?? json['senderId'];
    final rawSenderName = json['sender_name'] ?? json['sender'];
    final rawAvatar = json['sender_avatar'] ?? json['initials'];
    final rawCreatedAt = json['created_at'] ?? json['createdAt'];

    return ChatMessageModel(
      id: json['id'] is int ? json['id'] as int : int.parse(json['id'].toString()),
      channelId: rawChannelId is int
          ? rawChannelId
          : (int.tryParse(rawChannelId?.toString() ?? '0') ?? 0),
      senderId: rawSenderId is int
          ? rawSenderId
          : (int.tryParse(rawSenderId?.toString() ?? '0') ?? 0),
      senderName: rawSenderName as String? ?? 'Team Member',
      senderAvatar: rawAvatar as String?,
      message: json['message'] as String? ?? '',
      createdAt: rawCreatedAt as String? ?? '',
      time: json['time'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'channel_id': channelId,
      'sender_id': senderId,
      'sender_name': senderName,
      'sender_avatar': senderAvatar,
      'message': message,
      'created_at': createdAt,
      if (time != null) 'time': time,
    };
  }
}
