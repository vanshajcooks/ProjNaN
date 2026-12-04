import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../../auth/presentation/controllers/auth_state.dart';

class RecentActivityItem {
  final int id;
  final String activityType;
  final int points;
  final int xp;
  final String description;
  final String? projectName;
  final String? recordedAt;

  const RecentActivityItem({
    required this.id,
    required this.activityType,
    this.points = 0,
    this.xp = 0,
    required this.description,
    this.projectName,
    this.recordedAt,
  });

  factory RecentActivityItem.fromJson(Map<String, dynamic> json) {
    return RecentActivityItem(
      id: json['id'] is int ? json['id'] as int : int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      activityType: json['activity_type'] as String? ?? 'contribution',
      points: json['points'] is int ? json['points'] as int : int.tryParse(json['points']?.toString() ?? '0') ?? 0,
      xp: json['xp'] is int ? json['xp'] as int : int.tryParse(json['xp']?.toString() ?? '0') ?? 0,
      description: json['description'] as String? ?? '',
      projectName: json['project_name'] as String?,
      recordedAt: json['recorded_at'] as String?,
    );
  }
}

class DashboardStats {
  final int totalXp;
  final int contributionPoints;
  final int weeklyXp;
  final int weeklyPoints;
  final String weeklyXpText;
  final String weeklyPointsText;
  final int projectCount;
  final int activeProjectCount;
  final int pendingTaskCount;
  final int completedTaskCount;
  final String communityRank;
  final String communityTier;

  const DashboardStats({
    this.totalXp = 0,
    this.contributionPoints = 0,
    this.weeklyXp = 0,
    this.weeklyPoints = 0,
    this.weeklyXpText = '0 this week',
    this.weeklyPointsText = '0 pts this week',
    this.projectCount = 0,
    this.activeProjectCount = 0,
    this.pendingTaskCount = 0,
    this.completedTaskCount = 0,
    this.communityRank = '#1',
    this.communityTier = 'Top 10%',
  });

  factory DashboardStats.fromJson(Map<String, dynamic> json) {
    return DashboardStats(
      totalXp: json['totalXp'] is int ? json['totalXp'] as int : int.tryParse(json['totalXp']?.toString() ?? '0') ?? 0,
      contributionPoints: json['contributionPoints'] is int
          ? json['contributionPoints'] as int
          : int.tryParse(json['contributionPoints']?.toString() ?? '0') ?? 0,
      weeklyXp: json['weeklyXp'] is int ? json['weeklyXp'] as int : int.tryParse(json['weeklyXp']?.toString() ?? '0') ?? 0,
      weeklyPoints: json['weeklyPoints'] is int
          ? json['weeklyPoints'] as int
          : int.tryParse(json['weeklyPoints']?.toString() ?? '0') ?? 0,
      weeklyXpText: json['weeklyXpText'] as String? ?? '0 this week',
      weeklyPointsText: json['weeklyPointsText'] as String? ?? '0 pts this week',
      projectCount: json['projectCount'] is int
          ? json['projectCount'] as int
          : int.tryParse(json['projectCount']?.toString() ?? '0') ?? 0,
      activeProjectCount: json['activeProjectCount'] is int
          ? json['activeProjectCount'] as int
          : int.tryParse(json['activeProjectCount']?.toString() ?? '0') ?? 0,
      pendingTaskCount: json['pendingTaskCount'] is int
          ? json['pendingTaskCount'] as int
          : int.tryParse(json['pendingTaskCount']?.toString() ?? '0') ?? 0,
      completedTaskCount: json['completedTaskCount'] is int
          ? json['completedTaskCount'] as int
          : int.tryParse(json['completedTaskCount']?.toString() ?? '0') ?? 0,
      communityRank: json['communityRank'] as String? ?? '#1',
      communityTier: json['communityTier'] as String? ?? 'Top 10%',
    );
  }
}

class DashboardProgressData {
  final DashboardStats stats;
  final List<RecentActivityItem> recentActivities;

  const DashboardProgressData({
    this.stats = const DashboardStats(),
    this.recentActivities = const [],
  });

  factory DashboardProgressData.fromJson(Map<String, dynamic> json) {
    final statsJson = json['stats'] is Map<String, dynamic>
        ? json['stats'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final activities = (json['recentActivities'] as List?)
            ?.whereType<Map<String, dynamic>>()
            .map(RecentActivityItem.fromJson)
            .toList() ??
        const [];
    return DashboardProgressData(
      stats: DashboardStats.fromJson(statsJson),
      recentActivities: activities,
    );
  }
}

abstract class IDashboardProgressRepository {
  Future<DashboardProgressData> getDashboard();
}

class DashboardProgressRepository implements IDashboardProgressRepository {
  final ApiClient apiClient;

  DashboardProgressRepository({required this.apiClient});

  @override
  Future<DashboardProgressData> getDashboard() async {
    try {
      final response = await apiClient.get('/progress/dashboard');
      final data = response.data;
      if (data is Map<String, dynamic> && data['data'] is Map<String, dynamic>) {
        return DashboardProgressData.fromJson(data['data'] as Map<String, dynamic>);
      }
    } catch (_) {}
    return const DashboardProgressData();
  }
}

final dashboardProgressRepositoryProvider = Provider<IDashboardProgressRepository>((ref) {
  final client = ref.watch(apiClientProvider);
  return DashboardProgressRepository(apiClient: client);
});

class DashboardProgressNotifier extends Notifier<DashboardProgressData> {
  @override
  DashboardProgressData build() => const DashboardProgressData();

  Future<void> fetchDashboard() async {
    try {
      final repo = ref.read(dashboardProgressRepositoryProvider);
      final data = await repo.getDashboard();
      state = data;
    } catch (_) {}
  }
}

final dashboardProgressProvider =
    NotifierProvider<DashboardProgressNotifier, DashboardProgressData>(() {
  return DashboardProgressNotifier();
});
