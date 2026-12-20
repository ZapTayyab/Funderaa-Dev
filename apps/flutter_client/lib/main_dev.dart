import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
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
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform,
        );
      }
      
    } catch (e, stack) {
      ErrorHandler.log('Firebase initialization failed',
          error: e, stackTrace: stack);
    }

    runApp(const ProviderScope(child: FunderaaApp()));
  }, (error, stack) {
    ErrorHandler.log('Uncaught Zone Error', error: error, stackTrace: stack);
  });
}
