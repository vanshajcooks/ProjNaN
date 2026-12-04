class ChatChannelModel {
  final int id;
  final int projectId;
  final String name;
  final String slug;
  final String icon;
  final String type; // 'general', 'team', 'announcement'
  final int messageCount;
  final String? createdAt;

  const ChatChannelModel({
    required this.id,
    required this.projectId,
    required this.name,
    this.slug = '',
    this.icon = '#',
    this.type = 'general',
    this.messageCount = 0,
    this.createdAt,
  });

  factory ChatChannelModel.fromJson(Map<String, dynamic> json) {
    final name = json['name'] as String? ?? 'general';
    return ChatChannelModel(
      id: json['id'] is int ? json['id'] as int : int.parse(json['id'].toString()),
      projectId: json['project_id'] is int
          ? json['project_id'] as int
          : (int.tryParse((json['project_id'] ?? json['projectId'])?.toString() ?? '0') ?? 0),
      name: name,
      slug: json['slug'] as String? ?? name.toLowerCase().replaceAll(' ', '-'),
      icon: json['icon'] as String? ?? '#',
      type: json['type'] as String? ?? 'general',
      messageCount: json['message_count'] is int
          ? json['message_count'] as int
          : (int.tryParse((json['message_count'] ?? json['messageCount'])?.toString() ?? '0') ?? 0),
      createdAt: (json['created_at'] ?? json['createdAt']) as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'project_id': projectId,
      'name': name,
      'slug': slug,
      'icon': icon,
      'type': type,
      'message_count': messageCount,
      'created_at': createdAt,
    };
  }
}
