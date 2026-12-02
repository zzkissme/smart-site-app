// Google 로그인 · Google 가입 마무리 흐름 테스트 (Firebase 없이 인메모리 모드)
//
// 실제 웹 실행에서는 CloudBackend 가 Google 로그인 창(팝업 → 리디렉션)을 열고
// Firestore users/{uid} 문서로 가입 여부를 판단합니다. 이 테스트는 그 창 역할만
// 가짜 클라이언트(GoogleAuthClient)로 바꿔, 화면 분기가 맞는지 확인합니다.
//
//   1) 로그인 화면에 `Google로 계속하기` 버튼이 보이는지
//   2) 처음 로그인한 Google 계정 → `Google 가입 마무리` → 사업자 가입 → 관리자 화면
//   3) 직원으로 가입 마무리 → 업체 코드 확인 → 직원 화면
//   4) 이미 가입한 Google 계정 → 가입 마무리 없이 바로 진입
//   5) 가입 마무리 화면에서 취소하면 로그인 화면으로 돌아오는지
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_site_app/cloud_backend.dart';
import 'package:smart_site_app/main.dart';

/// Google 로그인 창을 대신하는 가짜 클라이언트.
/// [users] 를 차례로 돌려주고, null 이면 사용자가 창을 닫은 경우입니다.
class FakeGoogleAuth implements GoogleAuthClient {
  FakeGoogleAuth(this.users);

  final List<GoogleAuthUser?> users;
  int callCount = 0;

  @override
  Future<GoogleAuthUser?> signInWithGoogle() async {
    if (users.isEmpty) return null;
    final int index = callCount < users.length ? callCount : users.length - 1;
    callCount++;
    return users[index];
  }

  @override
  Future<GoogleAuthUser?> takeGoogleRedirectResult() async => null;
}

GoogleAuthUser _googleUser({
  required String uid,
  required String email,
  String displayName = '',
}) {
  return GoogleAuthUser(uid: uid, email: email, displayName: displayName);
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// 화면에 그려진 텍스트 중 'SITE-' 로 시작하는 업체 코드를 찾습니다.
String _issuedCode(WidgetTester tester) {
  final Iterable<String> texts = tester
      .widgetList<Text>(find.byType(Text))
      .map((Text t) => t.data ?? '')
      .where((String s) => s.startsWith('SITE-'));
  expect(texts, isNotEmpty, reason: '발급된 업체 코드가 화면에 없습니다');
  return texts.first;
}

Future<void> _openProfileAndSignOut(WidgetTester tester) async {
  await tester.tap(find.byTooltip('내 계정 · 업체 정보'));
  await tester.pumpAndSettle();
  await _tap(tester, find.text('로그아웃 / 다른 계정으로 전환'));
}

void _phoneSize(WidgetTester tester) {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = const Size(400, 1000);
  addTearDown(tester.view.reset);
}

void main() {
  testWidgets('로그인 화면에 Google로 계속하기 버튼이 보인다',
      (WidgetTester tester) async {
    _phoneSize(tester);

    await tester.pumpWidget(SmartSiteApp(googleAuth: FakeGoogleAuth(<GoogleAuthUser?>[])));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('auth-google-signin')), findsOneWidget);
    expect(find.text('Google로 계속하기'), findsOneWidget);
    expect(find.text('또는 이메일 계정으로'), findsOneWidget);
    // 기존 이메일 로그인도 그대로 있습니다.
    expect(find.text('이메일로 로그인'), findsOneWidget);
    expect(find.byKey(const Key('auth-signin-submit')), findsOneWidget);
  });

  testWidgets('Google 로그인 클라이언트가 없으면 Google 버튼을 그리지 않는다',
      (WidgetTester tester) async {
    _phoneSize(tester);

    await tester.pumpWidget(const SmartSiteApp());
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('auth-google-signin')), findsNothing);
    expect(find.byKey(const Key('auth-signin-submit')), findsOneWidget);
  });

  testWidgets('처음 로그인한 Google 계정은 가입 마무리를 거쳐 관리자 화면으로 들어간다',
      (WidgetTester tester) async {
    _phoneSize(tester);

    await tester.pumpWidget(SmartSiteApp(
      googleAuth: FakeGoogleAuth(<GoogleAuthUser?>[
        _googleUser(
          uid: 'google-owner-1',
          email: 'demo@gmail.com',
          displayName: '김대표',
        ),
      ]),
    ));
    await tester.pumpAndSettle();

    // ── 1) Google 버튼 → 처음 로그인한 계정이므로 가입 마무리 화면 ──────────
    await _tap(tester, find.byKey(const Key('auth-google-signin')));

    expect(find.text('Google 가입 마무리'), findsOneWidget);
    expect(find.textContaining('demo@gmail.com'), findsOneWidget);
    expect(find.text('Google 계정으로 인증됨'), findsOneWidget);

    // 이름은 Google 프로필 이름으로 미리 채워집니다. (수정 가능)
    final TextField nameField = tester.widget<TextField>(
      find.byKey(const Key('google-signup-name')),
    );
    expect(nameField.controller?.text, '김대표');

    // 사업자(관리자)가 기본 선택입니다.
    expect(find.text('사업자(관리자)'), findsOneWidget);
    expect(find.text('회사명'), findsOneWidget);

    // ── 2) 회사명 입력 → 가입 완료 → 바로 관리자 화면 ────────────────────
    await tester.enterText(
        find.byKey(const Key('google-signup-company')), '구글건설');
    await tester.enterText(
        find.byKey(const Key('google-signup-business-number')), '124-81-00998');
    await _tap(tester, find.byKey(const Key('google-signup-submit')));

    expect(find.text('사업자 계정 · 관리자 화면'), findsOneWidget);
    expect(find.text('Google 가입 마무리'), findsNothing);

    // 업체 코드(SITE-XXXX)가 자동 발급되어 대시보드에 보입니다.
    final String code = _issuedCode(tester);
    expect(RegExp(r'^SITE-\d{4}$').hasMatch(code), isTrue,
        reason: '업체 코드 형식이 SITE-XXXX 가 아닙니다: $code');
    expect(find.text('구글건설'), findsWidgets);
  });

  testWidgets('Google 직원 가입: 업체 코드를 확인하고 직원 화면으로 들어간다',
      (WidgetTester tester) async {
    _phoneSize(tester);

    await tester.pumpWidget(SmartSiteApp(
      googleAuth: FakeGoogleAuth(<GoogleAuthUser?>[
        // 1번째: 사업자(관리자) — 업체와 코드를 만듭니다.
        _googleUser(uid: 'google-owner-2', email: 'owner2@gmail.com', displayName: '김대표'),
        // 2번째: 직원 — 위에서 만든 업체 코드로 합류합니다.
        _googleUser(uid: 'google-staff-1', email: 'staff1@gmail.com', displayName: '박신입'),
      ]),
    ));
    await tester.pumpAndSettle();

    // ── 1) 사업자 가입으로 업체 코드 발급 ────────────────────────────────
    await _tap(tester, find.byKey(const Key('auth-google-signin')));
    expect(find.text('Google 가입 마무리'), findsOneWidget);
    await tester.enterText(
        find.byKey(const Key('google-signup-company')), '한빛건설');
    await tester.enterText(
        find.byKey(const Key('google-signup-business-number')), '124-81-00998');
    await _tap(tester, find.byKey(const Key('google-signup-submit')));
    final String code = _issuedCode(tester);

    // ── 2) 로그아웃 → 다른 Google 계정(직원) ─────────────────────────────
    await _openProfileAndSignOut(tester);
    expect(find.text('Google로 계속하기'), findsOneWidget);

    await _tap(tester, find.byKey(const Key('auth-google-signin')));
    expect(find.text('Google 가입 마무리'), findsOneWidget);
    expect(find.textContaining('staff1@gmail.com'), findsOneWidget);

    // ── 3) 직원 선택 → 업체 코드 입력(실시간 확인) → 직책 → 가입 완료 ────
    await _tap(tester, find.text('직원'));
    await tester.enterText(find.byKey(const Key('google-signup-code')), code);
    await tester.pumpAndSettle();
    expect(find.text('업체 확인 · 한빛건설'), findsOneWidget);

    await tester.enterText(
        find.byKey(const Key('google-signup-job-title')), '안전관리');
    await _tap(tester, find.byKey(const Key('google-signup-submit')));

    expect(find.text('직원 계정 · 직원 화면'), findsOneWidget);
    expect(find.text('박신입님, 안녕하세요'), findsOneWidget);
    expect(find.text('Google 가입 마무리'), findsNothing);
  });

  testWidgets('이미 가입한 Google 계정은 가입 마무리 없이 바로 들어간다',
      (WidgetTester tester) async {
    _phoneSize(tester);

    await tester.pumpWidget(SmartSiteApp(
      googleAuth: FakeGoogleAuth(<GoogleAuthUser?>[
        _googleUser(uid: 'google-owner-3', email: 'same@gmail.com', displayName: '이대표'),
      ]),
    ));
    await tester.pumpAndSettle();

    // ── 1) 이메일로 사업자 가입해 두고 로그아웃 ──────────────────────────
    await _tap(tester, find.text('회원가입'));
    await tester.enterText(
        find.byKey(const Key('auth-company-name')), '같은업체');
    await tester.enterText(find.byKey(const Key('auth-owner-name')), '이대표');
    await tester.enterText(
        find.byKey(const Key('auth-owner-login-id')), 'same@gmail.com');
    await tester.enterText(
        find.byKey(const Key('auth-owner-business-number')), '124-81-00998');
    await tester.enterText(
        find.byKey(const Key('auth-owner-password')), 'same1234');
    await _tap(tester, find.byKey(const Key('auth-owner-submit')));
    await _tap(tester, find.byKey(const Key('auth-start-admin')));
    expect(find.text('사업자 계정 · 관리자 화면'), findsOneWidget);
    await _openProfileAndSignOut(tester);

    // ── 2) 같은 이메일의 Google 계정으로 로그인 → 바로 관리자 화면 ───────
    await _tap(tester, find.byKey(const Key('auth-google-signin')));

    expect(find.text('사업자 계정 · 관리자 화면'), findsOneWidget);
    expect(find.text('Google 가입 마무리'), findsNothing);

    // 이름 · 업체는 기존 가입 정보를 그대로 씁니다. (업체 코드도 그대로)
    expect(find.text('같은업체'), findsWidgets);
    expect(_issuedCode(tester), startsWith('SITE-'));
  });

  testWidgets('Google 가입 마무리에서 취소하면 로그인 화면으로 돌아온다',
      (WidgetTester tester) async {
    _phoneSize(tester);

    await tester.pumpWidget(SmartSiteApp(
      googleAuth: FakeGoogleAuth(<GoogleAuthUser?>[
        _googleUser(uid: 'google-cancel', email: 'cancel@gmail.com'),
      ]),
    ));
    await tester.pumpAndSettle();

    await _tap(tester, find.byKey(const Key('auth-google-signin')));
    expect(find.text('Google 가입 마무리'), findsOneWidget);

    await _tap(tester, find.byKey(const Key('google-signup-cancel')));

    expect(find.text('Google 가입 마무리'), findsNothing);
    expect(find.text('이메일로 로그인'), findsOneWidget);
    expect(find.byKey(const Key('auth-google-signin')), findsOneWidget);
  });

  testWidgets('사용자가 Google 로그인 창을 닫으면 아무 일도 일어나지 않는다',
      (WidgetTester tester) async {
    _phoneSize(tester);

    await tester.pumpWidget(SmartSiteApp(
      googleAuth: FakeGoogleAuth(<GoogleAuthUser?>[null]),
    ));
    await tester.pumpAndSettle();

    await _tap(tester, find.byKey(const Key('auth-google-signin')));

    expect(find.text('이메일로 로그인'), findsOneWidget);
    expect(find.text('Google 가입 마무리'), findsNothing);
    expect(find.textContaining('Google 로그인'), findsNothing);
  });

  testWidgets('Google 가입 마무리 화면은 좁은 휴대폰 폭(360dp)에서도 넘치지 않는다',
      (WidgetTester tester) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(360, 740);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(SmartSiteApp(
      googleAuth: FakeGoogleAuth(<GoogleAuthUser?>[
        _googleUser(uid: 'google-narrow', email: 'narrow@gmail.com', displayName: '좁은화면'),
      ]),
    ));
    await tester.pumpAndSettle();

    // 로그인 화면 자체도 좁은 폭에서 오버플로 없이 그려집니다.
    expect(find.byKey(const Key('auth-google-signin')), findsOneWidget);
    expect(tester.takeException(), isNull);

    await _tap(tester, find.byKey(const Key('auth-google-signin')));
    expect(find.text('Google 가입 마무리'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // 직원 모드(업체 코드 · 직책 칸)도 넘치지 않습니다.
    await _tap(tester, find.text('직원'));
    expect(find.byKey(const Key('google-signup-code')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  group('Google 로그인 단위 테스트', () {
    test('Google 로그인 클라이언트가 없으면 안내 문구를 돌려준다', () async {
      final AppState state = AppState();
      addTearDown(state.dispose);

      expect(state.canUseGoogleSignIn, isFalse);
      final String? message = await state.signInWithGoogle();
      expect(message, '이 환경에서는 Google 로그인을 쓸 수 없습니다. 이메일로 로그인해 주세요.');
      expect(state.pendingGoogleUser, isNull);
    });

    test('팝업 차단 · 취소 코드를 구분한다', () {
      expect(isGooglePopupBlocked('popup-blocked'), isTrue);
      expect(isGooglePopupBlocked('operation-not-supported-in-this-environment'),
          isTrue);
      expect(isGooglePopupBlocked('popup-closed-by-user'), isFalse);

      expect(isGooglePopupCancelled('popup-closed-by-user'), isTrue);
      expect(isGooglePopupCancelled('cancelled-popup-request'), isTrue);
      expect(isGooglePopupCancelled('web-context-cancelled'), isTrue);
      expect(isGooglePopupCancelled('popup-blocked'), isFalse);
    });

    test('Google 로그인 오류는 한국어 안내로 바뀐다', () {
      expect(friendlyAuthError('account-exists-with-different-credential'),
          contains('이메일로 로그인'));
      expect(friendlyAuthError('popup-blocked'), contains('팝업'));
      expect(friendlyAuthError('google-sign-in-failed'), contains('Google 로그인'));
      expect(friendlyAuthError('unauthorized-domain'), contains('승인된 도메인'));
    });

    test('Firebase 사용자가 없으면 GoogleAuthUser 도 없다', () {
      expect(googleAuthUserFrom(null), isNull);
    });

    test('Google 이름이 비어 있으면 이메일 앞부분을 이름 기본값으로 쓴다', () {
      final GoogleAuthUser user =
          _googleUser(uid: 'u1', email: 'demo.worker@gmail.com');
      expect(user.suggestedName, 'demo.worker');

      final GoogleAuthUser named =
          _googleUser(uid: 'u2', email: 'x@gmail.com', displayName: ' 김대표 ');
      expect(named.suggestedName, '김대표');
    });
  });
}
