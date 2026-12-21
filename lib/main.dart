import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/state/preferences.dart';
import 'data/auth_storage.dart';
import 'data/cloud_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();

  // A bad config or a plugin/network failure must not produce a blank app:
  // CloudService.isConfigured already falls back to local-only when Supabase
  // is not initialized.
  String? initError;
  try {
    await Supabase.initialize(
      url: supabaseUrl,
      publishableKey: supabaseKey,
      authOptions: FlutterAuthClientOptions(
        localStorage: SalaryAuthStorage(prefs),
        persistSession: true,
        autoRefreshToken: true,
        detectSessionInUri: true,
      ),
    );
  } catch (error) {
    initError = error.toString();
  }

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        cloudServiceProvider.overrideWithValue(CloudService(prefs)),
        supabaseInitErrorProvider.overrideWithValue(initError),
      ],
      child: const SalaryCalendarApp(),
    ),
  );
}
