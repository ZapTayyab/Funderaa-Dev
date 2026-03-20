import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app.dart';
import 'core/config/firebase_options_dev.dart';
import 'core/errors/error_handler.dart';

void main() async {
  runZonedGuarded(() async {
    WidgetsFlutterBinding.ensureInitialized();

    // Global Error Handling
    FlutterError.onError = (details) {
      FlutterError.presentError(details);
      ErrorHandler.log('Flutter Error (DEV)', error: details.exception, stackTrace: details.stack);
    };

    PlatformDispatcher.instance.onError = (error, stack) {
      ErrorHandler.log('Platform Error (DEV)', error: error, stackTrace: stack);
      return true;
    };

    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    } catch (e, stack) {
      ErrorHandler.log('Firebase DEV initialization failed', error: e, stackTrace: stack);
    }

    runApp(const ProviderScope(child: VentureLinkApp()));
  }, (error, stack) {
    ErrorHandler.log('Uncaught Zone Error (DEV)', error: error, stackTrace: stack);
  });
}