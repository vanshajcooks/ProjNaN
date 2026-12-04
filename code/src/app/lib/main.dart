import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/routing/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/presentation/controllers/auth_state.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    const ProviderScope(
      child: ProjNanApp(),
    ),
  );
}

class ProjNanApp extends ConsumerStatefulWidget {
  const ProjNanApp({super.key});

  @override
  ConsumerState<ProjNanApp> createState() => _ProjNanAppState();
}

// Backward compatibility alias for existing test references
typedef ProbonApp = ProjNanApp;

class _ProjNanAppState extends ConsumerState<ProjNanApp> {
  @override
  void initState() {
    super.initState();
    // Check saved session in background
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(authNotifierProvider.notifier).checkAuthStatus();
    });
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      title: 'ProjNaN',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      routerConfig: router,
    );
  }
}
