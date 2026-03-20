import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app.dart';
import 'core/config/app_config.dart';
import 'services/functions_service.dart';
import 'core/errors/error_handler.dart';

void main() async {
  runZonedGuarded(() async {
    WidgetsFlutterBinding.ensureInitialized();

    // Global Error Handling
    FlutterError.onError = (details) {
      FlutterError.presentError(details);
      ErrorHandler.log('Flutter Error (PROD)', error: details.exception, stackTrace: details.stack);
    };

    PlatformDispatcher.instance.onError = (error, stack) {
      ErrorHandler.log('Platform Error (PROD)', error: error, stackTrace: stack);
      return true;
    };

    AppConfig.init(
      environment: AppEnvironment.prod,
      firebaseProjectId: const String.fromEnvironment('FIREBASE_PROJECT_ID'),
      functionsBaseUrl: const String.fromEnvironment('FUNCTIONS_BASE_URL'),
      useEmulator: false,
    );

    try {
      await Firebase.initializeApp();
      await FunctionsService.init();
    } catch (e, stack) {
      ErrorHandler.log('PROD initialization background services failed', error: e, stackTrace: stack);
    }

    runApp(const ProviderScope(child: VentureLinkApp()));
  }, (error, stack) {
    ErrorHandler.log('Uncaught Zone Error (PROD)', error: error, stackTrace: stack);
  });
}