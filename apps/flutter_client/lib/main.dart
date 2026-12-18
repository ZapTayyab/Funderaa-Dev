import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app.dart';
import 'firebase_options.dart';
import 'core/errors/error_handler.dart';
import 'core/storage/device_preferences.dart';
import 'services/blockchain_service.dart';
import 'services/firebase_service.dart' as app_firebase;

void main() async {
  runZonedGuarded(() async {
    WidgetsFlutterBinding.ensureInitialized();

    SharedPreferences? prefs;
    try {
      prefs = await SharedPreferences.getInstance();
    } catch (e, stack) {
      ErrorHandler.log('SharedPreferences initialization failed',
          error: e, stackTrace: stack);
    }

    const envKey = String.fromEnvironment('BLOCKCHAIN_PRIVATE_KEY');
    final hasCustomKey = envKey.isNotEmpty;
    debugPrint('BLOCKCHAIN_PRIVATE_KEY set: $hasCustomKey');

    if (!hasCustomKey && !kDebugMode) {
      debugPrint(
          'WARNING: BLOCKCHAIN_PRIVATE_KEY is not set in a release build.');
    }

    await BlockchainService.init(privateKey: envKey);

    // Global Error Handling
    FlutterError.onError = (details) {
      FlutterError.presentError(details);
      ErrorHandler.log('Flutter Error',
          error: details.exception, stackTrace: details.stack);
    };

    PlatformDispatcher.instance.onError = (error, stack) {
      ErrorHandler.log('Platform Error', error: error, stackTrace: stack);
      return true;
    };

    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform,
        );
      }
    } catch (e, stack) {
      ErrorHandler.log('Firebase initialization failed',
          error: e, stackTrace: stack);
    }

    if (prefs != null && !(prefs.getBool(kHasSeenOnboardingKey) ?? false)) {
      try {
        if (app_firebase.FirebaseService.auth.currentUser != null) {
          await prefs.setBool(kHasSeenOnboardingKey, true);
        }
      } catch (e, stack) {
        ErrorHandler.log('Onboarding migration check failed',
            error: e, stackTrace: stack);
      }
    }

    runApp(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
        child: const FunderaaApp(),
      ),
    );
  }, (error, stack) {
    ErrorHandler.log('Uncaught Zone Error', error: error, stackTrace: stack);
  });
}
