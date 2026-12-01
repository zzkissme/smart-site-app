// =============================================================================
//  Firebase 프로젝트 설정 (FlutterFire CLI 가 만드는 파일과 같은 구조)
// =============================================================================
//
//  프로젝트: smart-site-app-5aae6
//  지금 웹(Flutter Web)만 배포하므로 `web` 옵션만 채워 두었습니다.
//  iOS / Android 앱을 만들 때는 Firebase 콘솔에서 앱을 추가하고
//  아래 switch 에 ios / android 항목을 더하면 됩니다.
//
//  ※ 여기 있는 값(apiKey 등)은 웹 앱에서 공개되는 식별자입니다.
//    비밀값이 아니므로 저장소에 두어도 되지만, Firestore 보안 규칙으로
//    실제 데이터 접근을 통제해야 합니다.
// =============================================================================

import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  const DefaultFirebaseOptions._();

  /// 지금 실행 중인 플랫폼의 Firebase 설정
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
      case TargetPlatform.iOS:
        throw UnsupportedError(
          '이 프로젝트는 아직 웹만 설정되어 있습니다.\n'
          'iOS/Android 로 실행하려면 Firebase 콘솔에서 앱을 추가하고 '
          'lib/firebase_options.dart 에 해당 플랫폼 옵션을 넣어 주세요.',
        );
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions 는 웹에서만 설정되어 있습니다 '
          '($defaultTargetPlatform).',
        );
    }
  }

  /// 웹 앱 설정 — Firebase 콘솔 > 프로젝트 설정 > 내 앱 > 웹 앱의 firebaseConfig
  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyDLf0v7tKQ21I40e039lcqdFERr7uc-l_8',
    appId: '1:258220893377:web:09c17553011d37aa6b2040',
    messagingSenderId: '258220893377',
    projectId: 'smart-site-app-5aae6',
    authDomain: 'smart-site-app-5aae6.firebaseapp.com',
    storageBucket: 'smart-site-app-5aae6.firebasestorage.app',
  );
}
