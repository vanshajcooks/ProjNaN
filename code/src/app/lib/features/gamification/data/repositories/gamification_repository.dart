import '../../../../core/network/api_client.dart';
import '../models/achievement_model.dart';
import '../models/arena_challenge_model.dart';
import '../models/leaderboard_user_model.dart';

abstract class IGamificationRepository {
  Future<List<ArenaChallengeModel>> getArenaChallenges();
  Future<ArenaChallengeModel> createChallenge({
    required String title,
    required String description,
    int xpReward = 150,
    String tag = 'Challenge',
    String difficulty = 'Medium',
  });
  Future<void> deleteChallenge(int challengeId);
  Future<bool> acceptChallenge(int challengeId);
  Future<Map<String, dynamic>> completeChallenge(int challengeId, {String? evidence});
  Future<List<LeaderboardUserModel>> getLeaderboard({int limit = 20});
  Future<List<LeaderboardUserModel>> getLeaderboardByClass(int classId, {int limit = 20});
  Future<List<AchievementModel>> getAchievements();
}

class GamificationRepository implements IGamificationRepository {
  final ApiClient apiClient;

  GamificationRepository({required this.apiClient});

  @override
  Future<List<ArenaChallengeModel>> getArenaChallenges() async {
    final response = await apiClient.get('/gamification/arena');
    final data = response.data;
    if (data is Map<String, dynamic> && data['data'] != null) {
      final list = data['data'] as List;
      return list
          .map((item) => ArenaChallengeModel.fromJson(Map<String, dynamic>.from(item as Map)))
          .toList();
    }
    return [];
  }

  @override
  Future<ArenaChallengeModel> createChallenge({
    required String title,
    required String description,
    int xpReward = 150,
    String tag = 'Challenge',
    String difficulty = 'Medium',
  }) async {
    final response = await apiClient.post(
      '/gamification/arena',
      data: {
        'title': title.trim(),
        'description': description.trim(),
        'xpReward': xpReward,
        'tag': tag.trim(),
        'difficulty': difficulty,
      },
    );
    final data = response.data;
    if (data is Map<String, dynamic> && data['data'] != null) {
      return ArenaChallengeModel.fromJson(Map<String, dynamic>.from(data['data'] as Map));
    }
    throw Exception(data?['message'] ?? 'Failed to create challenge');
  }

  @override
  Future<void> deleteChallenge(int challengeId) async {
    await apiClient.delete('/gamification/arena/$challengeId');
  }

  @override
  Future<bool> acceptChallenge(int challengeId) async {
    final response = await apiClient.post('/gamification/arena/$challengeId/accept');
    final data = response.data;
    if (data is Map<String, dynamic> && data['success'] == true) {
      return true;
    }
    return response.statusCode == 200;
  }

  @override
  Future<Map<String, dynamic>> completeChallenge(int challengeId, {String? evidence}) async {
    final payload = <String, dynamic>{};
    if (evidence != null && evidence.trim().isNotEmpty) {
      payload['evidence'] = evidence.trim();
    }

    final response = await apiClient.post(
      '/gamification/arena/$challengeId/complete',
      data: payload,
    );
    final data = response.data;
    if (data is Map<String, dynamic>) {
      return data;
    }
    return {'success': true};
  }

  @override
  Future<List<LeaderboardUserModel>> getLeaderboard({int limit = 20}) async {
    final response = await apiClient.get('/gamification/leaderboard', queryParameters: {'limit': limit});
    final data = response.data;
    if (data is Map<String, dynamic> && data['data'] != null) {
      final list = data['data'] as List;
      return list
          .map((item) => LeaderboardUserModel.fromJson(Map<String, dynamic>.from(item as Map)))
          .toList();
    }
    return [];
  }

  @override
  Future<List<LeaderboardUserModel>> getLeaderboardByClass(int classId, {int limit = 20}) async {
    final response = await apiClient.get(
      '/gamification/leaderboard',
      queryParameters: {'limit': limit, 'classId': classId},
    );
    final data = response.data;
    if (data is Map<String, dynamic> && data['data'] != null) {
      final list = data['data'] as List;
      return list
          .map((item) => LeaderboardUserModel.fromJson(Map<String, dynamic>.from(item as Map)))
          .toList();
    }
    return [];
  }

  @override
  Future<List<AchievementModel>> getAchievements() async {
    final response = await apiClient.get('/gamification/achievements');
    final data = response.data;
    if (data is Map<String, dynamic> && data['data'] != null) {
      final list = data['data'] as List;
      return list
          .map((item) => AchievementModel.fromJson(Map<String, dynamic>.from(item as Map)))
          .toList();
    }
    return [];
  }
}
