import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app.dart';
import 'firebase_options.dart';
import 'core/errors/error_handler.dart';
import 'services/blockchain_service.dart';

void main() async {
  runZonedGuarded(() async {
    WidgetsFlutterBinding.ensureInitialized();

    const envKey = String.fromEnvironment('BLOCKCHAIN_PRIVATE_KEY');
    final hasCustomKey = envKey.isNotEmpty;
    debugPrint('BLOCKCHAIN_PRIVATE_KEY set: $hasCustomKey');
    await BlockchainService.init(privateKey: envKey);

    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      
      // Initialize App Check
      await FirebaseAppCheck.instance.activate(
        androidProvider: AndroidProvider.playIntegrity,
        appleProvider: AppleProvider.deviceCheck,
        webProvider: ReCaptchaV3Provider('recaptcha-v3-site-key'),
      );
    } catch (e, stack) {
      ErrorHandler.log('Firebase initialization failed',
          error: e, stackTrace: stack);
    }

    runApp(const ProviderScope(child: FunderaaApp()));
  }, (error, stack) {
    ErrorHandler.log('Uncaught Zone Error', error: error, stackTrace: stack);
  });
}
