// 로그인 · 업체코드 가입 흐름 테스트 (Firebase 없이 인메모리 모드로 실행)
//
// 이 테스트는 Firebase 를 초기화하지 않고 `SmartSiteApp()` 만 띄웁니다.
// (웹 실행에서는 main() 이 Firebase 를 초기화해 같은 화면이 실제 Firestore 로 동작합니다)
//
// 사업자 가입 → 업체 코드 발급 → 로그아웃 → 그 코드로 직원 가입
// → 관리자 화면 [직원 출근] 에 방금 가입한 직원이 보이는지까지 확인합니다.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_site_app/main.dart';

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

void main() {
  testWidgets('사업자 가입 → 코드 발급 → 직원 가입 → 관리자 화면 반영', (WidgetTester tester) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(400, 1000);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const SmartSiteApp());
    await tester.pumpAndSettle();

    // ── 1) 시작 화면 — 이메일 · 비밀번호 로그인 + 데모 체험 ─────────────
    expect(find.text('오늘도 출근'), findsOneWidget);
    expect(find.text('이메일로 로그인'), findsOneWidget);
    expect(find.byKey(const Key('auth-login-password')), findsOneWidget);
    expect(find.byKey(const Key('demo-employee')), findsOneWidget);
    expect(find.byKey(const Key('demo-owner')), findsOneWidget);

    // ── 2) 사업자 가입 ───────────────────────────────────────────────────
    await _tap(tester, find.text('회원가입'));
    await tester.enterText(find.byKey(const Key('auth-company-name')), '한빛건설');
    await tester.enterText(find.byKey(const Key('auth-owner-name')), '김대표');
    await tester.enterText(
        find.byKey(const Key('auth-owner-login-id')), 'hb@example.com');
    await tester.enterText(
        find.byKey(const Key('auth-owner-business-number')), '124-81-00998');
    await tester.enterText(
        find.byKey(const Key('auth-owner-password')), 'hanbit1234');
    await _tap(tester, find.byKey(const Key('auth-owner-submit')));

    // ── 3) 업체 코드 발급 화면 ───────────────────────────────────────────
    expect(find.text('가입이 완료되었습니다'), findsOneWidget);
    expect(find.text('한빛건설'), findsWidgets);
    final String code = _issuedCode(tester);
    expect(RegExp(r'^SITE-\d{4}$').hasMatch(code), isTrue,
        reason: '업체 코드 형식이 SITE-XXXX 가 아닙니다: $code');

    // ── 4) 관리자 화면 진입 → 대시보드에 업체 코드 표시 ──────────────────
    await _tap(tester, find.byKey(const Key('auth-start-admin')));
    expect(find.text('사업자 계정 · 관리자 화면'), findsOneWidget);
    expect(find.text(code), findsWidgets);

    // ── 5) 로그아웃 ─────────────────────────────────────────────────────
    await _openProfileAndSignOut(tester);
    expect(find.text('이메일로 로그인'), findsOneWidget);

    // ── 6) 직원 가입 (발급받은 업체 코드 입력) ───────────────────────────
    await _tap(tester, find.text('회원가입'));
    await _tap(tester, find.text('직원 가입').first);
    await tester.enterText(find.byKey(const Key('auth-join-code')), code);
    await tester.pumpAndSettle();
    expect(find.text('업체 확인 · 한빛건설'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('auth-join-name')), '박신입');
    await tester.enterText(
        find.byKey(const Key('auth-join-job-title')), '안전관리');
    await tester.enterText(
        find.byKey(const Key('auth-join-login-id')), 'park@example.com');
    await tester.enterText(
        find.byKey(const Key('auth-join-password')), 'park1234');
    await _tap(tester, find.byKey(const Key('auth-join-submit')));

    // 직원 계정으로는 직원 화면이 열립니다.
    expect(find.text('직원 계정 · 직원 화면'), findsOneWidget);
    expect(find.text('박신입님, 안녕하세요'), findsOneWidget);

    // ── 7) 관리자로 다시 로그인 → 직원 목록에 박신입 ────────────────────
    await _openProfileAndSignOut(tester);
    await tester.enterText(
        find.byKey(const Key('auth-login-id')), 'hb@example.com');
    await tester.enterText(
        find.byKey(const Key('auth-login-password')), 'hanbit1234');
    await _tap(tester, find.byKey(const Key('auth-signin-submit')));
    expect(find.text('사업자 계정 · 관리자 화면'), findsOneWidget);

    await _tap(tester, find.text('직원 출근'));
    expect(find.text('직원별 출근일수'), findsOneWidget);
    expect(find.text('박신입'), findsOneWidget);
  });

  testWidgets('비밀번호가 6자 미만이면 가입되지 않는다', (WidgetTester tester) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(400, 1000);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const SmartSiteApp());
    await tester.pumpAndSettle();

    await _tap(tester, find.text('회원가입'));
    await tester.enterText(find.byKey(const Key('auth-company-name')), '짧은비번');
    await tester.enterText(find.byKey(const Key('auth-owner-name')), '이대표');
    await tester.enterText(
        find.byKey(const Key('auth-owner-login-id')), 'short@example.com');
    await tester.enterText(
        find.byKey(const Key('auth-owner-business-number')), '124-81-00998');
    await tester.enterText(find.byKey(const Key('auth-owner-password')), '123');
    await _tap(tester, find.byKey(const Key('auth-owner-submit')));

    expect(find.text('비밀번호는 6자 이상 입력해 주세요.'), findsOneWidget);
    expect(find.text('가입이 완료되었습니다'), findsNothing);
  });

  testWidgets('비밀번호가 틀리면 로그인되지 않는다', (WidgetTester tester) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(400, 1000);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const SmartSiteApp());
    await tester.pumpAndSettle();

    await _tap(tester, find.text('회원가입'));
    await tester.enterText(find.byKey(const Key('auth-company-name')), '비번확인');
    await tester.enterText(find.byKey(const Key('auth-owner-name')), '박대표');
    await tester.enterText(
        find.byKey(const Key('auth-owner-login-id')), 'pw@example.com');
    await tester.enterText(
        find.byKey(const Key('auth-owner-business-number')), '124-81-00998');
    await tester.enterText(
        find.byKey(const Key('auth-owner-password')), 'correct123');
    await _tap(tester, find.byKey(const Key('auth-owner-submit')));
    await _tap(tester, find.byKey(const Key('auth-start-admin')));
    await _openProfileAndSignOut(tester);

    await tester.enterText(
        find.byKey(const Key('auth-login-id')), 'pw@example.com');
    await tester.enterText(
        find.byKey(const Key('auth-login-password')), 'wrong123');
    await _tap(tester, find.byKey(const Key('auth-signin-submit')));

    expect(find.text('이메일 또는 비밀번호가 올바르지 않습니다.'), findsOneWidget);
    expect(find.text('사업자 계정 · 관리자 화면'), findsNothing);
  });

  testWidgets('직원 데모로 둘러보면 관리자 전환 메뉴 없이 직원 화면만 뜬다',
      (WidgetTester tester) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(400, 1000);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const SmartSiteApp());
    await tester.pumpAndSettle();

    // 로그인 화면의 데모 버튼은 `김민수 · 직원`
    await _tap(tester, find.byKey(const Key('demo-employee')));

    // 직원 화면만 열리고, 역할 안내 바가 전환 탭 자리에 나옵니다.
    expect(find.text('직원 계정 · 직원 화면'), findsOneWidget);
    expect(find.textContaining('김민수님, 안녕하세요'), findsOneWidget);

    // 관리자 전환 탭은 어디에도 없습니다.
    expect(find.text('관리자 모드'), findsNothing);
    expect(find.text('직원 모드'), findsNothing);
    expect(find.text('대시보드'), findsNothing);
    expect(find.text('프로젝트'), findsNothing);

    // 직원 탭은 그대로 동작합니다.
    await _tap(tester, find.text('현장 일지'));
    expect(find.text('진행 중인 현장'), findsOneWidget);
    expect(find.text('관리자 모드'), findsNothing);
  });

  testWidgets('관리자 데모는 기존처럼 직원/관리자 전환 탭을 쓸 수 있다',
      (WidgetTester tester) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(400, 1000);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const SmartSiteApp());
    await tester.pumpAndSettle();

    await _tap(tester, find.byKey(const Key('demo-owner')));

    // 관리자 화면이 기본으로 열리고, 데모이므로 전환 탭이 유지됩니다.
    expect(find.text('관리자 모드'), findsOneWidget);
    expect(find.text('직원 모드'), findsOneWidget);
    expect(find.text('대시보드'), findsWidgets);
  });

  testWidgets('없는 업체 코드로는 직원 가입이 되지 않는다', (WidgetTester tester) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(400, 1000);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const SmartSiteApp());
    await tester.pumpAndSettle();

    await _tap(tester, find.text('회원가입'));
    await _tap(tester, find.text('직원 가입').first);
    await tester.enterText(
        find.byKey(const Key('auth-join-code')), 'SITE-0000');
    await tester.pumpAndSettle();
    expect(find.text('등록되지 않은 업체 코드입니다'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('auth-join-name')), '테스트');
    await tester.enterText(
        find.byKey(const Key('auth-join-login-id')), 'test@example.com');
    await tester.enterText(
        find.byKey(const Key('auth-join-password')), 'test1234');
    await _tap(tester, find.byKey(const Key('auth-join-submit')));

    expect(find.text('업체 코드를 찾을 수 없습니다. 사업자에게 코드를 확인해 주세요.'),
        findsOneWidget);
    // 여전히 가입 화면에 머문다
    expect(find.text('이메일로 로그인'), findsNothing);
  });
}
