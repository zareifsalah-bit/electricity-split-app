import 'package:supabase_flutter/supabase_flutter.dart';

import 'backend_config.dart';

class ToktokBackend {
  ToktokBackend._();

  static bool get isConfigured => BackendConfig.isConfigured;

  static Future<void> initialize() async {
    if (!BackendConfig.isConfigured) return;

    await Supabase.initialize(
      url: BackendConfig.supabaseUrl,
      anonKey: BackendConfig.supabaseAnonKey,
    );
  }

  static SupabaseClient get client {
    if (!isConfigured) {
      throw StateError(
        'Toktok backend is not configured. Supply SUPABASE_URL and SUPABASE_ANON_KEY at build time.',
      );
    }
    return Supabase.instance.client;
  }

  static User? get currentUser =>
      isConfigured ? Supabase.instance.client.auth.currentUser : null;
}
