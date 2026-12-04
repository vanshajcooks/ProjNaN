class MemberAnalyticsModel {
  final int userId;
  final String name;
  final String username;
  final String? avatar;
  final String role;
  final int contributionCount;
  final int xpEarned;
  final int tasksCompleted;
  final int percentage;

  const MemberAnalyticsModel({
    required this.userId,
    required this.name,
    required this.username,
    this.avatar,
    this.role = 'member',
    this.contributionCount = 0,
    this.xpEarned = 0,
    this.tasksCompleted = 0,
    this.percentage = 0,
  });

  factory MemberAnalyticsModel.fromJson(Map<String, dynamic> json) {
    return MemberAnalyticsModel(
      userId: json['userId'] is int
          ? json['userId'] as int
          : (int.tryParse(json['userId']?.toString() ?? '0') ?? 0),
      name: json['name'] as String? ?? '',
      username: json['username'] as String? ?? '',
      avatar: json['avatar'] as String?,
      role: json['role'] as String? ?? 'member',
      contributionCount: json['contributionCount'] is int
          ? json['contributionCount'] as int
          : int.tryParse(json['contributionCount']?.toString() ?? '0') ?? 0,
      xpEarned: json['xpEarned'] is int
          ? json['xpEarned'] as int
          : int.tryParse(json['xpEarned']?.toString() ?? '0') ?? 0,
      tasksCompleted: json['tasksCompleted'] is int
          ? json['tasksCompleted'] as int
          : int.tryParse(json['tasksCompleted']?.toString() ?? '0') ?? 0,
      percentage: json['percentage'] is int
          ? json['percentage'] as int
          : int.tryParse(json['percentage']?.toString() ?? '0') ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'userId': userId,
      'name': name,
      'username': username,
      'avatar': avatar,
      'role': role,
      'contributionCount': contributionCount,
      'xpEarned': xpEarned,
      'tasksCompleted': tasksCompleted,
      'percentage': percentage,
    };
  }
}

class ActivityTypeStat {
  final int count;
  final int xp;

  const ActivityTypeStat({this.count = 0, this.xp = 0});

  factory ActivityTypeStat.fromJson(Map<String, dynamic> json) {
    return ActivityTypeStat(
      count: json['count'] is int
          ? json['count'] as int
          : int.tryParse(json['count']?.toString() ?? '0') ?? 0,
      xp: json['xp'] is int
          ? json['xp'] as int
          : int.tryParse(json['xp']?.toString() ?? '0') ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {'count': count, 'xp': xp};
}

class VelocityPoint {
  final String date;
  final int count;
  final int xp;

  const VelocityPoint({
    required this.date,
    this.count = 0,
    this.xp = 0,
  });

  factory VelocityPoint.fromJson(Map<String, dynamic> json) {
    return VelocityPoint(
      date: json['date'] as String? ?? '',
      count: json['count'] is int
          ? json['count'] as int
          : int.tryParse(json['count']?.toString() ?? '0') ?? 0,
      xp: json['xp'] is int
          ? json['xp'] as int
          : int.tryParse(json['xp']?.toString() ?? '0') ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'date': date,
        'count': count,
        'xp': xp,
      };
}

class ProjectAnalyticsModel {
  final int totalTasks;
  final int completedTasks;
  final int completionRate;
  final int totalContributions;
  final int totalXp;
  final int recentVelocityCount;
  final Map<String, int> tasksByStatus;
  final Map<String, ActivityTypeStat> activityBreakdown;
  final List<MemberAnalyticsModel> memberAnalytics;
  final List<VelocityPoint> velocityTimeline;

  const ProjectAnalyticsModel({
    this.totalTasks = 0,
    this.completedTasks = 0,
    this.completionRate = 0,
    this.totalContributions = 0,
    this.totalXp = 0,
    this.recentVelocityCount = 0,
    this.tasksByStatus = const {},
    this.activityBreakdown = const {},
    this.memberAnalytics = const [],
    this.velocityTimeline = const [],
  });

  static int _parseInt(dynamic val) {
    if (val is int) return val;
    if (val is num) return val.round();
    return int.tryParse(val?.toString() ?? '0') ?? 0;
  }

  factory ProjectAnalyticsModel.fromJson(Map<String, dynamic> json) {
    // Backend nests totals inside `summary`, while older callers/tests pass top-level keys.
    final summary = json['summary'] is Map
        ? Map<String, dynamic>.from(json['summary'] as Map)
        : null;

    final statusMap = <String, int>{};
    if (json['tasksByStatus'] is Map) {
      (json['tasksByStatus'] as Map).forEach((k, v) {
        statusMap[k.toString()] = _parseInt(v);
      });
    }

    final actMap = <String, ActivityTypeStat>{};
    if (json['activityBreakdown'] is Map) {
      (json['activityBreakdown'] as Map).forEach((k, v) {
        if (v is Map) {
          actMap[k.toString()] = ActivityTypeStat.fromJson(Map<String, dynamic>.from(v));
        }
      });
    }

    final members = (json['memberAnalytics'] as List?)
            ?.whereType<Map>()
            .map((m) => MemberAnalyticsModel.fromJson(Map<String, dynamic>.from(m)))
            .toList() ??
        [];

    final velocity = (json['velocityTimeline'] as List?)
            ?.whereType<Map>()
            .map((v) => VelocityPoint.fromJson(Map<String, dynamic>.from(v)))
            .toList() ??
        [];

    return ProjectAnalyticsModel(
      totalTasks: _parseInt(summary?['totalTasks'] ?? json['totalTasks']),
      completedTasks: _parseInt(summary?['completedTasks'] ?? json['completedTasks']),
      completionRate: _parseInt(summary?['completionRate'] ?? json['completionRate']),
      totalContributions: _parseInt(summary?['totalContributions'] ?? json['totalContributions']),
      totalXp: _parseInt(summary?['totalXp'] ?? json['totalXp']),
      recentVelocityCount: _parseInt(summary?['recentVelocityCount'] ?? json['recentVelocityCount']),
      tasksByStatus: statusMap,
      activityBreakdown: actMap,
      memberAnalytics: members,
      velocityTimeline: velocity,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'totalTasks': totalTasks,
      'completedTasks': completedTasks,
      'completionRate': completionRate,
      'totalContributions': totalContributions,
      'totalXp': totalXp,
      'recentVelocityCount': recentVelocityCount,
      'tasksByStatus': tasksByStatus,
      'activityBreakdown': activityBreakdown.map((k, v) => MapEntry(k, v.toJson())),
      'memberAnalytics': memberAnalytics.map((m) => m.toJson()).toList(),
      'velocityTimeline': velocityTimeline.map((v) => v.toJson()).toList(),
    };
  }
}
