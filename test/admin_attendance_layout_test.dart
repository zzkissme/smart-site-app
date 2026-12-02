// 관리자 모드 [직원 출근] 탭 레이아웃 테스트
//
// 좁은 휴대폰 폭(360dp)과 넓은 화면에서 직원 카드·월 선택 바·요약 KPI 가
// 오버플로 없이 그려지는지 확인합니다. (RenderFlex overflow 는 테스트에서 예외로 잡힙니다)
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_site_app/main.dart';

/// 로그인 화면에서 데모 관리자(김대표)로 들어가 관리자 [직원 출근] 탭을 엽니다.
Future<void> _openAttendanceTab(WidgetTester tester) async {
  await tester.pumpWidget(const SmartSiteApp());
  await tester.pumpAndSettle();

  await tester.tap(find.byKey(const Key('demo-owner')));
  await tester.pumpAndSettle();

  await tester.tap(find.text('직원 출근'));
  await tester.pumpAndSettle();
}

Future<void> _setSize(WidgetTester tester, Size logicalSize) async {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = logicalSize;
  addTearDown(tester.view.reset);
}

void main() {
  testWidgets('좁은 폭(360x800) 로그인 화면이 오버플로 없이 그려진다', (WidgetTester tester) async {
    await _setSize(tester, const Size(360, 800));
    await tester.pumpWidget(const SmartSiteApp());
    await tester.pumpAndSettle();

    expect(find.text('이메일로 로그인'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // 회원가입(사업자 · 직원) 화면도 좁은 폭에서 확인
    await tester.tap(find.text('회원가입'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('직원 가입').first);
    await tester.pumpAndSettle();
    expect(find.text('업체 코드'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('좁은 폭(360x800) 관리자 대시보드에 업체 코드 카드가 그려진다', (WidgetTester tester) async {
    await _setSize(tester, const Size(360, 800));
    await tester.pumpWidget(const SmartSiteApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('demo-owner')));
    await tester.pumpAndSettle();

    expect(find.text('우리 업체'), findsOneWidget);
    expect(find.text('TEST-0000'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('좁은 폭(360x800)에서 직원 출근 탭이 오버플로 없이 그려진다', (WidgetTester tester) async {
    await _setSize(tester, const Size(360, 800));
    await _openAttendanceTab(tester);

    expect(find.text('직원별 출근일수'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // 지난달 뷰(출근일수가 채워진 달)도 확인
    await tester.tap(find.byTooltip('이전 달'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    // 하단 광고 배너 자리(52dp + 여백)가 생겨 첫 화면에는 직원 세 명까지만 보입니다.
    // 김민수 카드는 목록 아래쪽이라 스크롤해서 확인합니다. (배너가 있어도 목록은 그대로 스크롤됨)
    await tester.dragUntilVisible(
      find.text('김민수'),
      find.byType(ListView).first,
      const Offset(0, -120),
    );
    await tester.pumpAndSettle();
    expect(find.text('김민수'), findsOneWidget);

    // 직원 카드 → 출근 날짜 바텀시트
    await tester.tap(find.text('김민수'));
    await tester.pumpAndSettle();
    expect(find.text('출근 날짜'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('넓은 화면(1280x900)에서도 오버플로 없다', (WidgetTester tester) async {
    await _setSize(tester, const Size(1280, 900));
    await _openAttendanceTab(tester);

    expect(find.text('직원별 출근일수'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
