import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../auth/presentation/controllers/auth_state.dart';
import '../../data/models/achievement_model.dart';
import '../../data/models/arena_challenge_model.dart';
import '../../data/models/leaderboard_user_model.dart';
import '../../data/repositories/gamification_repository.dart';

final gamificationRepositoryProvider = Provider<IGamificationRepository>((ref) {
  final client = ref.watch(apiClientProvider);
  return GamificationRepository(apiClient: client);
});

class GamificationState {
  final bool isLoading;
  final bool isSubmitting;
  final List<ArenaChallengeModel> challenges;
  final List<LeaderboardUserModel> leaderboard;
  final List<AchievementModel> achievements;
  final String? errorMessage;
  final int activeTab; // 0: Arena Challenges, 1: Leaderboard, 2: Badges
  final int? selectedClassId;

  const GamificationState({
    this.isLoading = true,
    this.isSubmitting = false,
    this.challenges = const [],
    this.leaderboard = const [],
    this.achievements = const [],
    this.errorMessage,
    this.activeTab = 0,
    this.selectedClassId,
  });

  GamificationState copyWith({
    bool? isLoading,
    bool? isSubmitting,
    List<ArenaChallengeModel>? challenges,
    List<LeaderboardUserModel>? leaderboard,
    List<AchievementModel>? achievements,
    String? errorMessage,
    int? activeTab,
    int? selectedClassId,
    bool clearSelectedClass = false,
  }) {
    return GamificationState(
      isLoading: isLoading ?? this.isLoading,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      challenges: challenges ?? this.challenges,
      leaderboard: leaderboard ?? this.leaderboard,
      achievements: achievements ?? this.achievements,
      errorMessage: errorMessage,
      activeTab: activeTab ?? this.activeTab,
      selectedClassId: clearSelectedClass ? null : (selectedClassId ?? this.selectedClassId),
    );
  }
}

class GamificationNotifier extends Notifier<GamificationState> {
  @override
  GamificationState build() {
    Future.microtask(() => loadAll());
    return const GamificationState(isLoading: true);
  }

  Future<void> loadAll() async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final repo = ref.read(gamificationRepositoryProvider);
      final classId = state.selectedClassId;
      final results = await Future.wait([
        repo.getArenaChallenges(),
        classId != null ? repo.getLeaderboardByClass(classId) : repo.getLeaderboard(),
        repo.getAchievements(),
      ]);

      state = state.copyWith(
        isLoading: false,
        challenges: results[0] as List<ArenaChallengeModel>,
        leaderboard: results[1] as List<LeaderboardUserModel>,
        achievements: results[2] as List<AchievementModel>,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  Future<void> filterLeaderboard(int? classId) async {
    state = state.copyWith(
      selectedClassId: classId,
      clearSelectedClass: classId == null,
    );
    try {
      final repo = ref.read(gamificationRepositoryProvider);
      final list = classId != null
          ? await repo.getLeaderboardByClass(classId)
          : await repo.getLeaderboard();
      state = state.copyWith(leaderboard: list);
    } catch (e) {
      state = state.copyWith(errorMessage: e.toString());
    }
  }

  void setActiveTab(int tabIndex) {
    state = state.copyWith(activeTab: tabIndex);
  }

  Future<bool> createChallenge({
    required String title,
    required String description,
    int xpReward = 150,
    String tag = 'Challenge',
    String difficulty = 'Medium',
  }) async {
    state = state.copyWith(isSubmitting: true, errorMessage: null);
    try {
      final repo = ref.read(gamificationRepositoryProvider);
      final created = await repo.createChallenge(
        title: title,
        description: description,
        xpReward: xpReward,
        tag: tag,
        difficulty: difficulty,
      );
      state = state.copyWith(
        isSubmitting: false,
        challenges: [created, ...state.challenges],
      );
      return true;
    } catch (e) {
      state = state.copyWith(isSubmitting: false, errorMessage: e.toString());
      return false;
    }
  }

  Future<bool> deleteChallenge(int challengeId) async {
    try {
      final repo = ref.read(gamificationRepositoryProvider);
      await repo.deleteChallenge(challengeId);
      state = state.copyWith(
        challenges: state.challenges.where((c) => c.id != challengeId).toList(),
      );
      return true;
    } catch (e) {
      state = state.copyWith(errorMessage: e.toString());
      return false;
    }
  }

  Future<bool> acceptChallenge(int challengeId) async {
    try {
      final repo = ref.read(gamificationRepositoryProvider);
      final success = await repo.acceptChallenge(challengeId);
      if (success) {
        final updated = state.challenges.map((c) {
          if (c.id == challengeId) {
            return ArenaChallengeModel(
              id: c.id,
              title: c.title,
              description: c.description,
              xpReward: c.xpReward,
              tag: c.tag,
              difficulty: c.difficulty,
              userStatus: 'accepted',
              evidence: c.evidence,
              completedAt: c.completedAt,
            );
          }
          return c;
        }).toList();
        state = state.copyWith(challenges: updated);
      }
      return success;
    } catch (e) {
      state = state.copyWith(errorMessage: e.toString());
      return false;
    }
  }

  Future<bool> completeChallenge(int challengeId, String evidence) async {
    state = state.copyWith(isSubmitting: true);
    try {
      final repo = ref.read(gamificationRepositoryProvider);
      final result = await repo.completeChallenge(challengeId, evidence: evidence);
      final success = result['success'] == true;

      if (success) {
        final updated = state.challenges.map((c) {
          if (c.id == challengeId) {
            return ArenaChallengeModel(
              id: c.id,
              title: c.title,
              description: c.description,
              xpReward: c.xpReward,
              tag: c.tag,
              difficulty: c.difficulty,
              userStatus: 'completed',
              evidence: evidence,
              completedAt: DateTime.now().toIso8601String(),
            );
          }
          return c;
        }).toList();

        final achievements = await repo.getAchievements();
        final leaderboard = state.selectedClassId != null
            ? await repo.getLeaderboardByClass(state.selectedClassId!)
            : await repo.getLeaderboard();

        state = state.copyWith(
          isSubmitting: false,
          challenges: updated,
          achievements: achievements,
          leaderboard: leaderboard,
        );

        try {
          if (ref.exists(authNotifierProvider) &&
              ref.read(authNotifierProvider).isAuthenticated) {
            ref.read(authNotifierProvider.notifier).checkAuthStatus();
          }
        } catch (_) {}

        return true;
      }
      state = state.copyWith(isSubmitting: false);
      return false;
    } catch (e) {
      state = state.copyWith(isSubmitting: false, errorMessage: e.toString());
      return false;
    }
  }
}

final gamificationNotifierProvider =
    NotifierProvider<GamificationNotifier, GamificationState>(() {
  return GamificationNotifier();
});
