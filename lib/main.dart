import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'data/repositories/repositories.dart';
import 'services/supabase_service.dart';
import 'state/app_controller.dart';
import 'state/session_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await SupabaseService.initialize();
  } catch (error) {
    // The app still works with the local profile cache when the cloud is
    // unreachable; the UI surfaces the missing sync instead of faking it.
    debugPrint('Supabase initialisation failed: $error');
  }

  final prefs = await SharedPreferences.getInstance();
  final session = SessionController(
    auth: MockAuthRepository(prefs),
    prefs: SharedPrefsRepository(prefs),
  );
  await session.init();

  final app = AppController(
    session: session,
    notifications: MockNotificationRepository(),
  );

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<SessionController>.value(value: session),
        ChangeNotifierProvider<AppController>.value(value: app),
      ],
      child: const ChalooApp(),
    ),
  );
}
