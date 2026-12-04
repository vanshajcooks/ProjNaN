import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/auth/presentation/controllers/auth_state.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/register_screen.dart';
import '../../features/auth/presentation/screens/reset_password_screen.dart';
import '../../features/auth/presentation/screens/verify_email_screen.dart';
import '../../features/chat/presentation/screens/project_chat_screen.dart';
import '../../features/classes/presentation/screens/class_roster_screen.dart';
import '../../features/dashboard/presentation/screens/dashboard_screen.dart';
import '../../features/gamification/presentation/screens/weekly_arena_screen.dart';
import '../../features/notifications/presentation/screens/notifications_screen.dart';
import '../../features/projects/presentation/screens/explore_projects_screen.dart';
import '../../features/projects/presentation/screens/project_command_center_screen.dart';

CustomTransitionPage<void> _obsidianPage({
  required GoRouterState state,
  required Widget child,
}) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: const Duration(milliseconds: 240),
    reverseTransitionDuration: const Duration(milliseconds: 190),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.025),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
}

class RouterNotifier extends ChangeNotifier {
  final Ref _ref;

  RouterNotifier(this._ref) {
    _ref.listen<AuthState>(
      authNotifierProvider,
      (previous, next) => notifyListeners(),
    );
  }

  String? redirect(BuildContext context, GoRouterState state) {
    final authState = _ref.read(authNotifierProvider);
    final isAuthenticated = authState.isAuthenticated;
    final isPublicAuthRoute = state.matchedLocation == '/login' ||
        state.matchedLocation == '/register' ||
        state.matchedLocation == '/reset-password';
    final isVerifyEmailRoute = state.matchedLocation == '/verify-email';

    if (!isAuthenticated && !isPublicAuthRoute && !isVerifyEmailRoute) {
      return '/login';
    }

    if (isAuthenticated && isPublicAuthRoute) {
      return '/dashboard';
    }

    return null;
  }
}

final routerNotifierProvider = Provider<RouterNotifier>((ref) {
  return RouterNotifier(ref);
});

final routerProvider = Provider<GoRouter>((ref) {
  final notifier = ref.watch(routerNotifierProvider);

  return GoRouter(
    initialLocation: '/login',
    refreshListenable: notifier,
    redirect: notifier.redirect,
    routes: [
      GoRoute(
        path: '/',
        redirect: (context, state) => '/dashboard',
      ),
      GoRoute(
        path: '/login',
        pageBuilder: (context, state) => _obsidianPage(
          state: state,
          child: const LoginScreen(),
        ),
      ),
      GoRoute(
        path: '/register',
        pageBuilder: (context, state) => _obsidianPage(
          state: state,
          child: const RegisterScreen(),
        ),
      ),
      GoRoute(
        path: '/reset-password',
        pageBuilder: (context, state) {
          final token = state.uri.queryParameters['token'];
          return _obsidianPage(
            state: state,
            child: ResetPasswordScreen(initialToken: token),
          );
        },
      ),
      GoRoute(
        path: '/verify-email',
        pageBuilder: (context, state) {
          final token = state.uri.queryParameters['token'];
          return _obsidianPage(
            state: state,
            child: VerifyEmailScreen(initialToken: token),
          );
        },
      ),
      GoRoute(
        path: '/chat',
        pageBuilder: (context, state) {
          final idParam = state.uri.queryParameters['projectId'];
          final projectId = idParam != null ? int.tryParse(idParam) : null;
          final projectName = state.uri.queryParameters['name'];
          return _obsidianPage(
            state: state,
            child: ProjectChatScreen(
              projectId: projectId,
              projectName: projectName,
            ),
          );
        },
      ),
      GoRoute(
        path: '/dashboard',
        pageBuilder: (context, state) {
          final tabParam = state.uri.queryParameters['tab'];
          final tabIndex = int.tryParse(tabParam ?? '') ?? 0;
          return _obsidianPage(
            state: state,
            child: DashboardScreen(initialTab: tabIndex),
          );
        },
      ),
      GoRoute(
        path: '/projects',
        redirect: (context, state) => '/dashboard?tab=1',
      ),
      GoRoute(
        path: '/projects/:id',
        pageBuilder: (context, state) {
          final idStr = state.pathParameters['id'] ?? '0';
          final projectId = int.tryParse(idStr) ?? 0;
          return _obsidianPage(
            state: state,
            child: ProjectCommandCenterScreen(projectId: projectId),
          );
        },
      ),
      GoRoute(
        path: '/tasks',
        redirect: (context, state) => '/dashboard?tab=2',
      ),
      GoRoute(
        path: '/profile',
        redirect: (context, state) => '/dashboard?tab=3',
      ),
      GoRoute(
        path: '/arena',
        pageBuilder: (context, state) => _obsidianPage(
          state: state,
          child: const WeeklyArenaScreen(),
        ),
      ),
      GoRoute(
        path: '/explore',
        pageBuilder: (context, state) => _obsidianPage(
          state: state,
          child: const ExploreProjectsScreen(),
        ),
      ),
      GoRoute(
        path: '/notifications',
        pageBuilder: (context, state) => _obsidianPage(
          state: state,
          child: const NotificationsScreen(),
        ),
      ),
      GoRoute(
        path: '/classes/:id/roster',
        pageBuilder: (context, state) {
          final idStr = state.pathParameters['id'] ?? '0';
          final classId = int.tryParse(idStr) ?? 0;
          return _obsidianPage(
            state: state,
            child: ClassRosterScreen(classId: classId),
          );
        },
      ),
      GoRoute(
        path: '/projects/:id/chat',
        pageBuilder: (context, state) {
          final idStr = state.pathParameters['id'] ?? '0';
          final projectId = int.tryParse(idStr) ?? 0;
          final projectName = state.uri.queryParameters['name'];
          return _obsidianPage(
            state: state,
            child: ProjectChatScreen(
              projectId: projectId,
              projectName: projectName,
            ),
          );
        },
      ),
    ],
  );
});
