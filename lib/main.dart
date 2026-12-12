import 'dart:async';
import 'dart:ui' show PlatformDispatcher;
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'app.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Firebase is required by the whole app: if it fails, show why instead of
  // continuing and crashing later with a confusing "no-app" error.
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e, st) {
    runApp(_FirebaseInitErrorApp(message: '$e\n\n$st'));
    return;
  }

  // The services below are optional: a failure must not stop the app.
  // Debug tokens are for local development only. Release builds use the
  // platform attestation providers; register the app in Firebase App Check
  // before enforcing App Check in the Firebase console.
  try {
    await FirebaseAppCheck.instance.activate(
      androidProvider: kDebugMode
          ? AndroidProvider.debug
          : AndroidProvider.playIntegrity,
      appleProvider: kDebugMode
          ? AppleProvider.debug
          : AppleProvider.appAttest,
    );
  } catch (e) {
    // App Check must be configured in Firebase Console. Keep startup
    // available during setup, but log the failure for diagnostics.
    debugPrint('AppCheck activation failed: $e');
  }

  // Crash reporting (disabled in debug). Notifications are started later,
  // after sign-in, so the permission prompt is not shown on first launch.
  try {
    await FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(!kDebugMode);
    FlutterError.onError = (details) {
      FlutterError.presentError(details);
      FirebaseCrashlytics.instance.recordFlutterFatalError(details);
    };
    PlatformDispatcher.instance.onError = (error, stack) {
      FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
      return true;
    };
  } catch (e) {
    debugPrint('Crashlytics setup failed: $e');
  }

  runApp(const AnjezliApp());
}

class _FirebaseInitErrorApp extends StatelessWidget {
  const _FirebaseInitErrorApp({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Directionality(
              textDirection: TextDirection.rtl,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 40),
                  const Text('تعذّر تشغيل التطبيق',
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 10),
                  const Text('تحقق من اتصالك بالإنترنت ثم أغلق التطبيق وافتحه من جديد. إذا استمرت المشكلة تواصل مع الدعم.',
                      style: TextStyle(height: 1.6)),
                  if (kDebugMode) ...[
                    const SizedBox(height: 20),
                    Text(message,
                        style: const TextStyle(color: Colors.red, fontSize: 11),
                        textDirection: TextDirection.ltr),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
