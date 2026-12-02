// 초대 링크(`?code=업체코드`) 테스트
//
//   1) 순수 함수 — 링크 만들기 · 주소에서 코드 읽기 (쿼리 · 해시 모두)
//   2) 앱을 초대 링크로 열면 회원가입 → 직원 탭에 업체 코드가 미리 채워지는지
//   3) Google로 계속하기로 처음 가입해도 `Google 가입 마무리` 화면에 코드가 이어지는지
//
// Firebase 없이 인메모리 모드로 실행합니다.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_site_app/cloud_backend.dart';
import 'package:smart_site_app/invite_link.dart';
import 'package:smart_site_app/main.dart';

/// Google 로그인 창을 대신하는 가짜 클라이언트 (google_auth_test 와 같은 모양)
class _FakeGoogleAuth implements GoogleAuthClient {
  _FakeGoogleAuth(this.users);

  final List<GoogleAuthUser?> users;

  @override
  Future<GoogleAuthUser?> signInWithGoogle() async {
    if (users.isEmpty) return null;
    return users.first;
  }

  @override
  Future<GoogleAuthUser?> takeGoogleRedirectResult() async => null;
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void _phoneSize(WidgetTester tester) {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = const Size(400, 1000);
  addTearDown(tester.view.reset);
}

String _codeFieldText(WidgetTester tester, String key) {
  final TextField field = tester.widget<TextField>(find.byKey(Key(key)));
  return field.controller?.text ?? '';
}

void main() {
  group('초대 링크 만들기', () {
    test('지금 앱 주소에 ?code= 만 남긴다 (기존 쿼리 · 해시는 지운다)', () {
      final Uri base =
          Uri.parse('https://zzkissme.github.io/smart-site-app/?v=406900e#top');
      expect(
        buildInviteLink('SITE-1234', baseUri: base),
        'https://zzkissme.github.io/smart-site-app/?code=SITE-1234',
      );
    });

    test('로컬 · 하위 경로 주소도 그대로 쓴다', () {
      expect(
        buildInviteLink('TEST-0000',
            baseUri: Uri.parse('http://localhost:5173/smart-site-app/#/')),
        'http://localhost:5173/smart-site-app/?code=TEST-0000',
      );
    });

    test('주소를 읽을 수 없는 환경(file:)이면 배포 주소를 쓴다', () {
      expect(
        buildInviteLink('SITE-1234',
            baseUri: Uri.parse('file:///Users/demo/smart_site_app/index.html')),
        'https://zzkissme.github.io/smart-site-app/?code=SITE-1234',
      );
    });
  });

  group('주소에서 업체 코드 읽기', () {
    test('쿼리 파라미터 ?code=', () {
      expect(
        inviteCodeFromUri(
            Uri.parse('https://zzkissme.github.io/smart-site-app/?code=SITE-1234')),
        'SITE-1234',
      );
      // 다른 파라미터가 섞여 있어도 읽는다 (캐시 버전 v=... 등)
      expect(
        inviteCodeFromUri(Uri.parse(
            'https://zzkissme.github.io/smart-site-app/?v=abc&code=site-1234')),
        'SITE-1234',
      );
    });

    test('해시 라우팅(#/signup?code=, #code=)도 방어적으로 읽는다', () {
      expect(
        inviteCodeFromUri(
            Uri.parse('https://zzkissme.github.io/smart-site-app/#/signup?code=SITE-1234')),
        'SITE-1234',
      );
      expect(
        inviteCodeFromUri(
            Uri.parse('https://zzkissme.github.io/smart-site-app/#code=SITE-1234')),
        'SITE-1234',
      );
    });

    test('없거나 쓸 수 없는 값은 null', () {
      expect(inviteCodeFromUri(Uri.parse('https://zzkissme.github.io/smart-site-app/')),
          isNull);
      expect(
        inviteCodeFromUri(
            Uri.parse('https://zzkissme.github.io/smart-site-app/?code=')),
        isNull,
      );
      expect(
        inviteCodeFromUri(Uri.parse(
            'https://zzkissme.github.io/smart-site-app/?code=%3Cscript%3E')),
        isNull,
      );
      expect(inviteCodeFromUri(Uri.parse('file:///tmp/index.html')), isNull);
    });
  });

  testWidgets('초대 링크로 열면 회원가입 → 직원 탭에 업체 코드가 미리 채워진다',
      (WidgetTester tester) async {
    _phoneSize(tester);

    await tester.pumpWidget(SmartSiteApp(
      initialUri: Uri.parse(
          'https://zzkissme.github.io/smart-site-app/?code=TEST-0000'),
    ));
    await tester.pumpAndSettle();

    // 로그인 탭이 아니라 회원가입 → 직원 가입 화면으로 열립니다.
    expect(find.byKey(const Key('auth-join-code')), findsOneWidget);
    expect(find.byKey(const Key('auth-join-submit')), findsOneWidget);
    expect(_codeFieldText(tester, 'auth-join-code'), 'TEST-0000');

    // 입력한 것처럼 업체 확인까지 이어집니다.
    expect(find.text('업체 확인 · 테스트기업'), findsOneWidget);
    expect(find.text('등록되지 않은 업체 코드입니다'), findsNothing);
  });

  testWidgets('초대 링크의 코드는 대문자로 다듬어 채워진다',
      (WidgetTester tester) async {
    _phoneSize(tester);

    await tester.pumpWidget(SmartSiteApp(
      initialUri: Uri.parse(
          'https://zzkissme.github.io/smart-site-app/?code=site-1234'),
    ));
    await tester.pumpAndSettle();

    expect(_codeFieldText(tester, 'auth-join-code'), 'SITE-1234');
    // 없는 코드이므로 안내만 뜨고, 입력칸은 그대로 남습니다.
    expect(find.text('등록되지 않은 업체 코드입니다'), findsOneWidget);
  });

  testWidgets('우리 업체 카드의 링크 버튼은 초대 링크를, 코드만 복사는 코드를 넣는다',
      (WidgetTester tester) async {
    _phoneSize(tester);

    // 클립보드로 나간 값을 그대로 받아 봅니다.
    String? copied;
    final TestDefaultBinaryMessenger messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform,
        (MethodCall call) async {
      if (call.method == 'Clipboard.setData') {
        copied = (call.arguments as Map<Object?, Object?>)['text'] as String?;
      }
      return null;
    });
    addTearDown(() => messenger
        .setMockMethodCallHandler(SystemChannels.platform, null));

    await tester.pumpWidget(const SmartSiteApp());
    await tester.pumpAndSettle();

    // 데모 사업자로 대시보드에 들어가면 맨 위에 `우리 업체` 카드가 있습니다.
    await _tap(tester, find.byKey(const Key('demo-owner')));
    expect(find.text('업체 코드'), findsWidgets);

    await _tap(tester, find.byTooltip('초대 링크 복사'));
    expect(copied, 'https://zzkissme.github.io/smart-site-app/?code=TEST-0000');
    expect(
      find.text('초대 링크가 복사되었습니다. 직원이 열면 업체 코드가 자동 입력돼요'),
      findsOneWidget,
    );

    await _tap(tester, find.byKey(const Key('copy-company-code-only')));
    expect(copied, 'TEST-0000');
  });

  testWidgets('초대 링크가 없으면 지금처럼 로그인 화면으로 열린다',
      (WidgetTester tester) async {
    _phoneSize(tester);

    await tester.pumpWidget(SmartSiteApp(
      initialUri: Uri.parse('https://zzkissme.github.io/smart-site-app/'),
    ));
    await tester.pumpAndSettle();

    expect(find.text('이메일로 로그인'), findsOneWidget);
    expect(find.byKey(const Key('auth-join-code')), findsNothing);
  });

  testWidgets('Google로 처음 가입해도 초대 링크의 업체 코드가 이어진다',
      (WidgetTester tester) async {
    _phoneSize(tester);

    await tester.pumpWidget(SmartSiteApp(
      initialUri: Uri.parse(
          'https://zzkissme.github.io/smart-site-app/?code=TEST-0000'),
      googleAuth: _FakeGoogleAuth(<GoogleAuthUser?>[
        const GoogleAuthUser(
          uid: 'google-invited-1',
          email: 'invited@gmail.com',
          displayName: '박신입',
        ),
      ]),
    ));
    await tester.pumpAndSettle();

    // 초대 링크로 열린 화면에서 Google 버튼을 누르면 가입 마무리 화면
    await _tap(tester, find.byKey(const Key('auth-google-signin')));
    expect(find.text('Google 가입 마무리'), findsOneWidget);

    // 직원이 미리 선택되고 업체 코드도 채워져 있습니다.
    expect(find.byKey(const Key('google-signup-code')), findsOneWidget);
    expect(find.byKey(const Key('google-signup-company')), findsNothing);
    expect(_codeFieldText(tester, 'google-signup-code'), 'TEST-0000');
    expect(find.text('업체 확인 · 테스트기업'), findsOneWidget);
  });
}
