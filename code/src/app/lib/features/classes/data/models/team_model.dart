class TeamModel {
  final int id;
  final String name;
  final int? classId;
  final String? className;
  final int? leaderId;
  final String? leaderName;
  final String? memberRole;
  final bool isMember;
  final int memberCount;
  final int projectCount;

  const TeamModel({
    required this.id,
    required this.name,
    this.classId,
    this.className,
    this.leaderId,
    this.leaderName,
    this.memberRole,
    this.isMember = false,
    this.memberCount = 0,
    this.projectCount = 0,
  });

  factory TeamModel.fromJson(Map<String, dynamic> json) {
    final role = json['member_role'] as String?;
    final rawIsMember = json['is_member'];
    final isMember = rawIsMember == 1 ||
        rawIsMember == true ||
        (rawIsMember == null && role != null && role != 'none');

    return TeamModel(
      id: json['id'] is int ? json['id'] as int : int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      name: json['name'] as String? ?? '',
      classId: json['class_id'] is int ? json['class_id'] as int : int.tryParse(json['class_id']?.toString() ?? ''),
      className: json['class_name'] as String?,
      leaderId: json['leader_id'] is int ? json['leader_id'] as int : int.tryParse(json['leader_id']?.toString() ?? ''),
      leaderName: json['leader_name'] as String?,
      memberRole: role,
      isMember: isMember,
      memberCount: json['member_count'] is int
          ? json['member_count'] as int
          : int.tryParse(json['member_count']?.toString() ?? '0') ?? 0,
      projectCount: json['project_count'] is int
          ? json['project_count'] as int
          : int.tryParse(json['project_count']?.toString() ?? '0') ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'class_id': classId,
      'class_name': className,
      'leader_id': leaderId,
      'leader_name': leaderName,
      'member_role': memberRole,
      'is_member': isMember ? 1 : 0,
      'member_count': memberCount,
      'project_count': projectCount,
    };
  }
}
