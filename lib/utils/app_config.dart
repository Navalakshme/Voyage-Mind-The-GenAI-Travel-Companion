import 'package:flutter/foundation.dart';

/// Client-safe configuration loaded via `--dart-define` with safe public defaults.
/// Never store private AI API keys in Flutter client assets or `.env`.
class AppConfig {
  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://mleugqgykdhflyhocyaz.supabase.co',
  );

  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Im1sZXVncWd5a2RoZmx5aG9jeWF6Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3ODQwNjEyNDYsImV4cCI6MjA5OTYzNzI0Nn0.UBFitgn2pn4yJWiP2bUb5m1YUqlfa2xaiYTw4yToXMk',
  );

  static const String _configuredBackend = String.fromEnvironment(
    'AI_BACKEND_URL',
    defaultValue: '',
  );

  /// On Web, defaults to same-origin (`/api/...`). On Android/iOS, defaults to production Vercel URL.
  static String get apiBaseUrl {
    if (_configuredBackend.isNotEmpty) {
      return _configuredBackend.endsWith('/')
          ? _configuredBackend.substring(0, _configuredBackend.length - 1)
          : _configuredBackend;
    }
    return kIsWeb ? '' : 'https://voyagemind-rho.vercel.app';
  }
}
