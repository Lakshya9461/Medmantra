import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/theme/app_theme.dart';
import 'core/routing/app_router.dart';
import 'features/auth/auth_provider.dart';

class MedMantraApp extends ConsumerStatefulWidget {
  const MedMantraApp({super.key});

  @override
  ConsumerState<MedMantraApp> createState() => _MedMantraAppState();
}

class _MedMantraAppState extends ConsumerState<MedMantraApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Temporarily disabled: This causes an infinite loop because the OS 
      // biometric dialog itself triggers paused/resumed lifecycle events.
      // ref.read(authControllerProvider.notifier).lockApp();
    }
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(appRouterProvider);

    return MaterialApp.router(
      title: 'MedMantra',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,
      routerConfig: router,
    );
  }
}

