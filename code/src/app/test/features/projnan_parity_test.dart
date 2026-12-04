import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:probon_app/core/network/api_client.dart';
import 'package:probon_app/core/theme/app_theme.dart';
import 'package:probon_app/core/widgets/obsidian_motion.dart';
import 'package:probon_app/core/widgets/projnan_logo.dart';
import 'package:probon_app/features/auth/data/models/user_model.dart';
import 'package:probon_app/features/chat/data/models/chat_message_model.dart';
import 'package:probon_app/features/classes/data/models/team_model.dart';
import 'package:probon_app/features/gamification/data/models/leaderboard_user_model.dart';
import 'package:probon_app/features/notifications/data/repositories/notifications_repository.dart';
import 'package:probon_app/features/projects/data/models/project_analytics_model.dart';
import 'package:probon_app/features/tasks/data/models/task_model.dart';

class MockApiClient extends Mock implements ApiClient {}

void main() {
  group('ProjNaN Backend Contract & Parity Tests', () {
    test('ChatMessageModel parses backend camelCase chatService payload', () {
      final msg = ChatMessageModel.fromJson({
        'id': 42,
        'channelId': 7,
        'senderId': 12,
        'sender': 'Rahul Verma',
        'initials': 'RV',
        'message': 'Deployed WebSocket + SSE bridge',
        'createdAt': '2026-12-03T18:30:00.000Z',
        'time': '18:30',
      });

      expect(msg.id, 42);
      expect(msg.channelId, 7);
      expect(msg.senderId, 12);
      expect(msg.senderName, 'Rahul Verma');
      expect(msg.senderAvatar, 'RV');
      expect(msg.displayTime, '18:30');
    });

    test('ProjectAnalyticsModel parses nested summary and velocityTimeline', () {
      final analytics = ProjectAnalyticsModel.fromJson({
        'projectId': 1,
        'summary': {
          'totalTasks': 10,
          'completedTasks': 7,
          'completionRate': 70,
          'totalContributions': 35,
          'totalXp': 1250,
          'recentVelocityCount': 14,
        },
        'tasksByStatus': {'Completed': 7, 'Planned': 3},
        'velocityTimeline': [
          {'date': '2026-12-01', 'count': 4, 'xp': 120},
          {'date': '2026-12-02', 'count': 2, 'xp': 80},
        ],
      });

      expect(analytics.totalTasks, 10);
      expect(analytics.completedTasks, 7);
      expect(analytics.completionRate, 70);
      expect(analytics.totalContributions, 35);
      expect(analytics.totalXp, 1250);
      expect(analytics.recentVelocityCount, 14);
      expect(analytics.velocityTimeline.length, 2);
      expect(analytics.velocityTimeline.first.count, 4);
    });

    test('NotificationsRepository parses backend { items, unreadCount } envelope', () async {
      final mockClient = MockApiClient();
      final repo = NotificationsRepository(apiClient: mockClient);

      when(
        () => mockClient.get(
          '/notifications',
          queryParameters: {'unreadOnly': false, 'limit': 50},
        ),
      ).thenAnswer(
        (_) async => Response(
          requestOptions: RequestOptions(path: '/notifications'),
          statusCode: 200,
          data: {
            'success': true,
            'data': {
              'items': [
                {
                  'id': 9,
                  'user_id': 2,
                  'title': 'Verification Approved',
                  'message': 'Great PR coverage!',
                  'type': 'task_verification',
                  'is_read': 0,
                  'created_at': '2026-12-03T10:00:00Z',
                },
              ],
              'unreadCount': 1,
            },
          },
        ),
      );

      final items = await repo.getNotifications();
      expect(items.length, 1);
      expect(items.first.id, 9);
      expect(items.first.isRead, false);
    });

    test('TaskModel parses verification confidence_score and explanation', () {
      final task = TaskModel.fromJson({
        'id': 5,
        'project_id': 2,
        'title': 'Build CI Pipeline',
        'status': 'Verification Pending',
        'verification': {
          'confidence_score': 0.88,
          'explanation': 'Matched PR #14 and passing checks',
          'verification_state': 'pending',
        },
      });

      expect(task.verification, isNotNull);
      expect(task.verification!.confidencePercent, 88);
      expect(task.verification!.explanation, 'Matched PR #14 and passing checks');
    });

    test('TeamModel, LeaderboardUserModel, and UserModel parse extended fields', () {
      final team = TeamModel.fromJson({
        'id': 3,
        'class_id': 1,
        'name': 'Team Obsidian',
        'is_member': 1,
        'leader_name': 'Aryan Patel',
      });
      expect(team.isMember, true);
      expect(team.leaderName, 'Aryan Patel');

      final leader = LeaderboardUserModel.fromJson({
        'id': 2,
        'name': 'Priya',
        'username': 'priya',
        'position': 1,
        'xp': 920,
        'badges': [
          {'title': 'Ship It', 'badge_icon': '🚀'},
        ],
      });
      expect(leader.badges.length, 1);
      expect(leader.badges.first.title, 'Ship It');

      final user = UserModel.fromJson({
        'id': 1,
        'name': 'Vanshaj',
        'username': 'vanshaj',
        'email': 'v@example.com',
        'role': 'student',
        'github_username': 'vanshajcooks',
        'bio': 'Full-stack engineer',
        'email_verified': 1,
      });
      expect(user.githubUsername, 'vanshajcooks');
      expect(user.bio, 'Full-stack engineer');
      expect(user.emailVerified, true);
    });

    testWidgets('ProjNanLogo renders PROJNaN. branding cleanly', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: const Scaffold(body: Center(child: ProjNanLogo())),
        ),
      );

      expect(find.byWidgetPredicate((w) => w is RichText), findsWidgets);
    });

    testWidgets('Obsidian motion primitives animate and settle cleanly', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: ObsidianCanvas(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ObsidianEntrance(
                      index: 0,
                      child: const EditorialSectionHeader(
                        eyebrow: 'TELEMETRY',
                        title: 'Sprint Overview',
                        countBadge: '4 ACTIVE',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TactilePressCard(
                      accentColor: AppTheme.cobalt,
                      onTap: () {},
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: const [
                          AnimatedMetricCounter(
                            value: 75,
                            suffix: '%',
                            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                          ),
                          SizedBox(height: 8),
                          AnimatedTelemetryBar(value: 0.75, color: AppTheme.cobalt),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('TELEMETRY'), findsOneWidget);
      expect(find.text('Sprint Overview'), findsOneWidget);
      expect(find.text('4 ACTIVE'), findsOneWidget);
      expect(find.text('75%'), findsOneWidget);
    });
  });
}
