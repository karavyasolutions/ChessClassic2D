import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'features/settings/providers/settings_providers.dart';
import 'shared/widgets/build_error_view.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Errors are logged, never shown raw to players. (Flutter's default
  // handler already logs framework errors.) There is no crash reporting
  // service: the app makes no network requests.
  PlatformDispatcher.instance.onError = (error, stack) {
    debugPrint('Uncaught error: $error\n$stack');
    return true; // handled: keep the app running
  };
  if (kReleaseMode) ErrorWidget.builder = (_) => const BuildErrorView();

  // Portrait only (PDF: "Android phones and tablets, portrait").
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  final prefs = await SharedPreferences.getInstance();

  runApp(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: const ChessApp(),
    ),
  );
}
