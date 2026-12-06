import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/config/app_config.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/presentation/screens/auth_gate.dart';

void main() {
  runApp(const ProviderScope(child: PokeBattleGroundApp()));
}

class PokeBattleGroundApp extends StatelessWidget {
  const PokeBattleGroundApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PokeBattleGround',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      // A corner ribbon on dev/staging builds, so a test build is never
      // mistaken for the real app (and nobody tests prod by accident).
      builder: AppConfig.isProd
          ? null
          : (context, child) => Banner(
              message: AppConfig.environment.name.toUpperCase(),
              location: BannerLocation.topEnd,
              color: AppConfig.environment == AppEnvironment.staging
                  ? const Color(0xFFE67E22)
                  : const Color(0xFF8E44AD),
              child: child,
            ),
      // AuthGate decides between the splash, the login screen, and Home.
      home: const AuthGate(),
    );
  }
}
