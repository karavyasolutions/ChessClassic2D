import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

/// Firebase (Analytics + Crashlytics). Android only for now: it is configured
/// by android/app/google-services.json; iOS has no GoogleService-Info.plist
/// yet and web is not a release target.
///
/// Analytics needs no code: once Firebase starts it records the automatic
/// events (first open, sessions, app updates). Crashlytics receives uncaught
/// errors from release builds only, so debugging never pollutes the reports.
class FirebaseService {
  FirebaseService._();

  static bool _ready = false;

  static bool get supported => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// Starts Firebase. A failure is logged and the app runs without it.
  static Future<void> initialize() async {
    if (!supported) return;
    try {
      await Firebase.initializeApp();
      await FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(!kDebugMode);
      _ready = true;
    } catch (e) {
      debugPrint('Firebase unavailable: $e');
    }
  }

  /// Sends a framework error (build, layout, paint) to Crashlytics.
  static void recordFlutterError(FlutterErrorDetails details) {
    if (_ready) FirebaseCrashlytics.instance.recordFlutterError(details);
  }

  /// Sends an uncaught async error to Crashlytics.
  static void recordError(Object error, StackTrace stack) {
    if (_ready) FirebaseCrashlytics.instance.recordError(error, stack);
  }
}
