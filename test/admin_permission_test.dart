// 직원 관리자 권한 설정 테스트 (Firebase 없이 인메모리 모드로 실행)
//
// 1) 사업자가 직원에게 관리자 권한을 켜고 끌 수 있고, 권한을 줘도 그 직원은
//    회사 직원 명단(출근 체크 · 프로젝트 인원 배정)에 그대로 남는지
// 2) 관리자 권한을 받은 직원은 [직원 모드 / 관리자 모드] 를 오갈 수 있는지
// 3) 권한이 없는 일반 직원은 예전처럼 직원 화면만 보이는지
// 4) 권한 설정 화면이 사업자 계정에서만 열리는지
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

void _useTestView(WidgetTester tester) {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = const Size(430, 1000);
  addTearDown(tester.view.reset);
}

Future<void> _openProfileAndSignOut(WidgetTester tester) async {
  await tester.tap(find.byTooltip('내 계정 · 업체 정보'));
  await tester.pumpAndSettle();
  await _tap(tester, find.text('로그아웃 / 다른 계정으로 전환'));
}

/// 권한 설정 바텀시트를 닫습니다. (시트는 Navigator 위에 떠 있습니다)
Future<void> _closeSheet(WidgetTester tester) async {
  final Finder sheet = find.byType(EmployeePermissionSheet);
  expect(sheet, findsOneWidget);
  Navigator.of(tester.element(sheet)).pop();
  await tester.pumpAndSettle();
}

/// 사업자 가입 → 업체 코드 발급 → 관리자 화면 시작. 발급된 업체 코드를 돌려줍니다.
Future<String> _signUpOwner(WidgetTester tester) async {
  await _tap(tester, find.text('회원가입'));
  await tester.enterText(find.byKey(const Key('auth-company-name')), '한빛건설');
  await tester.enterText(find.byKey(const Key('auth-owner-name')), '김대표');
  await tester.enterText(
      find.byKey(const Key('auth-owner-business-number')), '124-81-00998');
  await tester.enterText(
      find.byKey(const Key('auth-owner-login-id')), 'hb@example.com');
  await tester.enterText(
      find.byKey(const Key('auth-owner-password')), 'hanbit1234');
  await _tap(tester, find.byKey(const Key('auth-owner-submit')));
  final String code = _issuedCode(tester);
  await _tap(tester, find.byKey(const Key('auth-start-admin')));
  return code;
}

/// 직원 가입 (업체 코드 입력) — 가입하면 직원 화면으로 들어갑니다.
Future<void> _joinEmployee(WidgetTester tester, String code) async {
  await _tap(tester, find.text('회원가입'));
  await _tap(tester, find.text('직원 가입').first);
  await tester.enterText(find.byKey(const Key('auth-join-code')), code);
  await tester.pumpAndSettle();
  await tester.enterText(find.byKey(const Key('auth-join-name')), '박신입');
  await tester.enterText(
      find.byKey(const Key('auth-join-job-title')), '안전관리');
  await tester.enterText(
      find.byKey(const Key('auth-join-login-id')), 'park@example.com');
  await tester.enterText(
      find.byKey(const Key('auth-join-password')), 'park1234');
  await _tap(tester, find.byKey(const Key('auth-join-submit')));
}

Future<void> _signInOwner(WidgetTester tester) async {
  await tester.enterText(
      find.byKey(const Key('auth-login-id')), 'hb@example.com');
  await tester.enterText(
      find.byKey(const Key('auth-login-password')), 'hanbit1234');
  await _tap(tester, find.byKey(const Key('auth-signin-submit')));
}

Future<void> _signInEmployee(WidgetTester tester) async {
  await tester.enterText(
      find.byKey(const Key('auth-login-id')), 'park@example.com');
  await tester.enterText(
      find.byKey(const Key('auth-login-password')), 'park1234');
  await _tap(tester, find.byKey(const Key('auth-signin-submit')));
}

/// 지금 열려 있는 권한 설정 시트에서 직원 [name] 의 스위치를 찾습니다.
Finder _switchOf(WidgetTester tester, String name) {
  final AppState state =
      tester.widget<EmployeePermissionSheet>(find.byType(EmployeePermissionSheet)).state;
  final CompanyMember member =
      state.employeesForPermission.firstWhere((CompanyMember m) => m.name == name);
  return find.byKey(Key('permission-switch-${member.uid}'));
}

void main() {
  test('사업자는 직원의 관리자 권한을 켜고 끌 수 있고, 직원 명단에는 그대로 남는다', () async {
    final AppState state = AppState();

    final SignupResult owner = await state.createCompanyAccount(
      companyName: '한빛건설',
      ownerName: '김대표',
      businessNumber: '124-81-00998',
      email: 'hb@example.com',
      password: 'hanbit1234',
    );
    expect(owner.isSuccess, isTrue);
    state.startSession(owner.account!);
    expect(state.canManageAdminPermissions, isTrue, reason: '사업자는 권한 설정을 할 수 있어야 합니다');

    final SignupResult employee = await state.joinCompany(
      code: state.currentCompany!.code,
      name: '박신입',
      email: 'park@example.com',
      password: 'park1234',
      jobTitle: '안전관리',
    );
    expect(employee.isSuccess, isTrue);

    // 권한 설정 목록에는 사업자와 직원이 함께, 직원은 권한 없음(직원) 상태
    final CompanyMember before =
        state.employeesForPermission.firstWhere((CompanyMember m) => m.name == '박신입');
    expect(before.hasAdminAccess, isFalse);
    expect(before.roleLabel, '안전관리');
    expect(state.companyMembers.first.isOwner, isTrue, reason: '사업자가 목록 맨 위에 옵니다');

    // ── 권한 켜기 ─────────────────────────────────────────────────────────
    expect(await state.setMemberAdminAccess(before.uid, hasAdminAccess: true), isNull);
    final CompanyMember granted =
        state.employeesForPermission.firstWhere((CompanyMember m) => m.name == '박신입');
    expect(granted.hasAdminAccess, isTrue);

    // 직원 계정 자체도 관리자 화면을 쓸 수 있는 상태가 됩니다.
    final Account employeeAccount =
        state.accounts.firstWhere((Account a) => a.loginId == 'park@example.com');
    expect(employeeAccount.role, UserRole.employee,
        reason: '권한을 줘도 역할은 직원 그대로입니다 (직원 명단 유지)');
    expect(employeeAccount.hasAdminAccess, isTrue);
    expect(employeeAccount.canUseAdminWorkspace, isTrue);

    // 직원 명단(출근 체크 · 프로젝트 인원 배정 대상)에 그대로 남아 있습니다.
    expect(state.employees.map((Employee e) => e.name), contains('박신입'));

    // ── 권한 끄기 ─────────────────────────────────────────────────────────
    expect(await state.setMemberAdminAccess(before.uid, hasAdminAccess: false), isNull);
    final Account revoked =
        state.accounts.firstWhere((Account a) => a.loginId == 'park@example.com');
    expect(revoked.hasAdminAccess, isFalse);
    expect(revoked.canUseAdminWorkspace, isFalse);
    expect(state.employees.map((Employee e) => e.name), contains('박신입'));
  });

  testWidgets('사업자가 직원에게 권한을 주면 그 직원은 직원 모드·관리자 모드를 오간다',
      (WidgetTester tester) async {
    _useTestView(tester);
    await tester.pumpWidget(const SmartSiteApp());
    await tester.pumpAndSettle();

    // ── 사업자 가입 → 대시보드 '우리 업체' 카드의 권한 설정 ────────────────
    final String code = await _signUpOwner(tester);
    expect(find.text('사업자 계정 · 관리자 화면'), findsOneWidget);
    expect(find.text('직원 관리자 권한 설정'), findsOneWidget);

    await _tap(tester, find.text('직원 관리자 권한 설정'));
    expect(find.byType(EmployeePermissionSheet), findsOneWidget);
    // 아직 직원이 없으면 안내 문구
    expect(
      find.text('업체 코드로 직원이 가입하면 여기서 관리자 권한을 줄 수 있습니다'),
      findsOneWidget,
    );
    await _closeSheet(tester);

    // ── 직원 가입 (권한 없음) ─────────────────────────────────────────────
    await _openProfileAndSignOut(tester);
    await _joinEmployee(tester, code);
    expect(find.text('직원 계정 · 직원 화면'), findsOneWidget);
    expect(find.text('관리자 모드'), findsNothing, reason: '권한 없는 직원은 관리자 화면이 없습니다');

    // ── 사업자가 권한 켜기 ────────────────────────────────────────────────
    await _openProfileAndSignOut(tester);
    await _signInOwner(tester);
    await _tap(tester, find.text('직원 관리자 권한 설정'));

    expect(find.text('박신입'), findsOneWidget);
    expect(find.text('안전관리 · park@example.com'), findsOneWidget);
    await tester.tap(_switchOf(tester, '박신입'));
    await tester.pumpAndSettle();

    expect(find.textContaining('관리자 권한을 주었습니다'), findsWidgets);
    expect(find.text('관리자'), findsOneWidget, reason: '권한 배지가 관리자로 바뀝니다');
    await _closeSheet(tester);

    // ── 직원 로그인 → 전환 탭이 열려 있다 ────────────────────────────────
    await _openProfileAndSignOut(tester);
    await _signInEmployee(tester);

    expect(find.text('직원 모드'), findsOneWidget);
    expect(find.text('관리자 모드'), findsOneWidget);
    expect(find.text('박신입님, 안녕하세요'), findsOneWidget,
        reason: '권한을 받아도 기본은 직원 화면입니다');

    // 관리자 모드로 전환하면 대시보드가 열립니다.
    await _tap(tester, find.text('관리자 모드'));
    // 대시보드가 열리면 맨 위 요약에 '총 투입인원'·'작업 일수'가 보입니다.
    expect(find.text('총 투입인원'), findsOneWidget);
    expect(find.text('대시보드'), findsWidgets);
    // 직원에게는 권한 설정 버튼이 없습니다 (사업자만).
    expect(find.byKey(const Key('manage-permissions-button')), findsNothing);

    // 직원 모드로 다시 돌아오기
    await _tap(tester, find.text('직원 모드'));
    expect(find.text('박신입님, 안녕하세요'), findsOneWidget);

    // ── 사업자가 권한을 거두면 다시 직원 화면만 ──────────────────────────
    await _openProfileAndSignOut(tester);
    await _signInOwner(tester);
    await _tap(tester, find.text('직원 관리자 권한 설정'));
    await tester.tap(_switchOf(tester, '박신입'));
    await tester.pumpAndSettle();
    expect(find.textContaining('관리자 권한을 껐습니다'), findsWidgets);
    await _closeSheet(tester);

    await _openProfileAndSignOut(tester);
    await _signInEmployee(tester);
    expect(find.text('직원 계정 · 직원 화면'), findsOneWidget);
    expect(find.text('관리자 모드'), findsNothing);
    expect(find.text('직원 모드'), findsNothing);
  });

  testWidgets('권한 없는 직원에게는 프로필 시트에도 권한 설정 메뉴가 없다',
      (WidgetTester tester) async {
    _useTestView(tester);
    await tester.pumpWidget(const SmartSiteApp());
    await tester.pumpAndSettle();

    final String code = await _signUpOwner(tester);
    await _openProfileAndSignOut(tester);
    await _joinEmployee(tester, code);

    // 직원: 프로필 시트에 권한 설정 메뉴가 없습니다.
    await tester.tap(find.byTooltip('내 계정 · 업체 정보'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('profile-manage-permissions')), findsNothing);
    expect(find.text('직원 관리자 권한 설정'), findsNothing);

    // 사업자: 프로필 시트에 메뉴가 있고, 누르면 권한 설정이 열립니다.
    await _tap(tester, find.text('로그아웃 / 다른 계정으로 전환'));
    await _signInOwner(tester);
    await tester.tap(find.byTooltip('내 계정 · 업체 정보'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('profile-manage-permissions')), findsOneWidget);
    await _tap(tester, find.byKey(const Key('profile-manage-permissions')));
    expect(find.byType(EmployeePermissionSheet), findsOneWidget);
    expect(find.text('박신입'), findsOneWidget);
  });

  testWidgets('데모 사업자가 김민수에게 권한을 주면 데모 직원도 관리자 모드를 쓸 수 있다',
      (WidgetTester tester) async {
    _useTestView(tester);
    await tester.pumpWidget(const SmartSiteApp());
    await tester.pumpAndSettle();

    await _tap(tester, find.byKey(const Key('demo-owner')));
    await _tap(tester, find.text('직원 관리자 권한 설정'));
    expect(find.text('김민수'), findsWidgets);

    await tester.tap(_switchOf(tester, '김민수'));
    await tester.pumpAndSettle();
    expect(find.textContaining('관리자 권한을 주었습니다'), findsWidgets);
    await _closeSheet(tester);

    // 데모 직원으로 들어가면 전환 탭이 열려 있습니다.
    await _openProfileAndSignOut(tester);
    await _tap(tester, find.byKey(const Key('demo-employee')));
    expect(find.text('직원 모드'), findsOneWidget);
    expect(find.text('관리자 모드'), findsOneWidget);
    expect(find.textContaining('김민수님, 안녕하세요'), findsOneWidget);
  });
}
