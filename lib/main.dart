import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/services/ads_service.dart';
import 'core/services/firebase_service.dart';
import 'features/rewards/data/reward_repository.dart';
import 'features/settings/providers/settings_providers.dart';
import 'shared/widgets/build_error_view.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await FirebaseService.initialize();

  // Errors are logged, never shown raw to players, and (release builds)
  // reported to Crashlytics.
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    FirebaseService.recordFlutterError(details);
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    debugPrint('Uncaught error: $error\n$stack');
    FirebaseService.recordError(error, stack);
    return true; // handled: keep the app running
  };
  if (kReleaseMode) ErrorWidget.builder = (_) => const BuildErrorView();

  // Portrait only (PDF: "Android phones and tablets, portrait").
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  await AdsService.instance.initialize();

  final prefs = await SharedPreferences.getInstance();
  await RewardRepository(prefs).initializeRewards();

  runApp(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: const ChessApp(),
    ),
  );
}
