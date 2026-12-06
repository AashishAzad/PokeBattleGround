import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;

/// Which backend this build talks to.
enum AppEnvironment { dev, staging, prod }

/// Central place for environment-specific configuration. Nothing else in
/// the app should ever hardcode a URL — change it here.
///
/// The environment is picked at BUILD time, never by editing this file:
///
///   flutter run                                  -> prod (the default)
///   flutter run --dart-define=ENV=staging        -> staging on Render
///   flutter run --dart-define=ENV=dev            -> backend on this PC
///   flutter run --dart-define=ENV=dev --dart-define=DEV_HOST=192.168.1.100
///                                                -> backend on this PC, from
///                                                   a physical phone on the
///                                                   same Wi-Fi (PC's LAN IP
///                                                   from `ipconfig`)
///
/// Prod is the default so a release build can never accidentally ship
/// pointing at staging or a laptop. Non-prod builds show a corner banner.
class AppConfig {
  AppConfig._(); // prevents instantiation — this class is a static namespace

  static const String _prodUrl = 'https://pokebattleground-api.onrender.com';
  static const String _stagingUrl =
      'https://pokebattleground-api-staging.onrender.com';
  static const int _devPort = 3000;

  static const String _envName = String.fromEnvironment(
    'ENV',
    defaultValue: 'prod',
  );
  // Only for ENV=dev on a physical phone: the PC's LAN IP.
  static const String _devHost = String.fromEnvironment('DEV_HOST');
  // Escape hatch that wins over everything: any other backend URL.
  static const String _overrideUrl = String.fromEnvironment('API_BASE_URL');

  static AppEnvironment get environment => switch (_envName) {
    'dev' => AppEnvironment.dev,
    'staging' => AppEnvironment.staging,
    'prod' => AppEnvironment.prod,
    _ => throw ArgumentError(
      'Unknown ENV "$_envName" — use dev, staging or prod.',
    ),
  };

  static bool get isProd => environment == AppEnvironment.prod;

  static String get apiBaseUrl {
    if (_overrideUrl.isNotEmpty) return _overrideUrl;
    return switch (environment) {
      AppEnvironment.prod => _prodUrl,
      AppEnvironment.staging => _stagingUrl,
      AppEnvironment.dev => _devUrl,
    };
  }

  static String get _devUrl {
    if (_devHost.isNotEmpty) return 'http://$_devHost:$_devPort';
    // The Android emulator maps the host PC's localhost to 10.0.2.2 —
    // 'localhost' inside the emulator is the emulator itself.
    if (!kIsWeb && Platform.isAndroid) return 'http://10.0.2.2:$_devPort';
    // Web, Windows/macOS desktop and the iOS simulator reach it directly.
    return 'http://localhost:$_devPort';
  }
}
