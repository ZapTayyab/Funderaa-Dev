import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    return const FirebaseOptions(
      apiKey: 'AIzaSyAThU6LmnMwta98ZRWfnD34jgnHIy9596A',
      appId: '1:1042264372635:android:6e82633a99ca41ea591d3e',
      messagingSenderId: '1042264372635',
      projectId: 'venturelink-dev',
      storageBucket: 'venturelink-dev.firebasestorage.app',
    );
  }
}
