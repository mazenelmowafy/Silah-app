import 'package:firebase_core/firebase_core.dart';

/// املأ القيمتين المكتوب عليهم PASTE من Firebase Console (انظر README).
class DefaultFirebaseOptions {
  static const FirebaseOptions android = FirebaseOptions(
    // نفس الـ Web API Key اللي حطيته في كود الـ ESP32 (AIza...)
    apiKey: 'AIzaSyD750KzftcfQQ5r-BQnWG9t_kYZa8B1EvY',
    // Project settings → Your apps → Android app → App ID  (1:1074399297305:android:xxxxxxxx)
    appId: '1:1074399297305:android:6cc5e257ae9c68f7df4f88',
    messagingSenderId: '1074399297305',
    projectId: 'silah-b7f03',
    databaseURL:
        'https://silah-b7f03-default-rtdb.europe-west1.firebasedatabase.app',
  );
}
