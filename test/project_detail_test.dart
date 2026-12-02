// 관리자 모드 프로젝트 상세 — 시작일 · 일별 출근 인원 리스트 테스트
//
// · 상단(총 인원 지표 바로 아래)에 시작일이 보이는지
// · 하단에 날짜별 인원수 리스트가 큰 'N명' 배지로 보이는지
// · 프로젝트 생성 때 시작일을 고를 수 있고, 목록 카드에 그 날짜가 반영되는지
// · 좁은 휴대폰 폭(360dp)에서도 오버플로 없이 그려지는지
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_site_app/main.dart';

/// 로그인 화면에서 데모 관리자(김대표)로 들어가 [프로젝트] 탭을 엽니다.
Future<void> _openProjectTab(WidgetTester tester) async {
  await tester.pumpWidget(const SmartSiteApp());
  await tester.pumpAndSettle();

  await tester.tap(find.byKey(const Key('demo-owner')));
  await tester.pumpAndSettle();

  await tester.tap(find.text('프로젝트'));
  await tester.pumpAndSettle();
}

/// [하남 A-2 물류센터 신축] 프로젝트 상세 시트를 엽니다.
Future<void> _openFirstProjectDetail(WidgetTester tester) async {
  await tester.tap(find.text('하남 A-2 물류센터 신축').first);
  await tester.pumpAndSettle();
}

Future<void> _setSize(WidgetTester tester, Size logicalSize) async {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = logicalSize;
  addTearDown(tester.view.reset);
}

String _formatDate(DateTime date) =>
    '${date.year}.${date.month.toString().padLeft(2, '0')}'
    '.${date.day.toString().padLeft(2, '0')}';

void main() {
  testWidgets('프로젝트 상세 상단에 시작일, 하단에 일별 출근 인원 배지가 보인다', (WidgetTester tester) async {
    await _setSize(tester, const Size(1280, 900));
    await _openProjectTab(tester);
    await _openFirstProjectDetail(tester);

    // 상단 — 총 투입인원(연인원) 지표는 그대로 두고 시작일이 함께 보입니다.
    // 하남 A-2 일지 8명 + 7명 = 15명 (대시보드 카드·상단 숫자와 같은 값)
    expect(find.text('총 투입인원'), findsOneWidget);
    expect(find.text('15명'), findsOneWidget);
    expect(find.text('시작일'), findsOneWidget);
    // 시드 프로젝트의 시작일 2026-09-01 (화)
    expect(find.text('2026.09.01 (화)'), findsOneWidget);

    // 하단 — 날짜별 인원수 리스트
    expect(find.text('일별 출근 인원'), findsOneWidget);
    // 오늘 일지: 일지에 적힌 투입 인원 8명 (이름은 3명만 등록)
    expect(find.text('8명'), findsOneWidget);
    // 어제 일지: 7명
    expect(find.text('7명'), findsOneWidget);

    expect(tester.takeException(), isNull);
  });

  testWidgets('좁은 폭(360x800)에서도 프로젝트 상세가 오버플로 없이 그려진다', (WidgetTester tester) async {
    await _setSize(tester, const Size(360, 800));
    await _openProjectTab(tester);
    await _openFirstProjectDetail(tester);

    expect(find.text('시작일'), findsOneWidget);
    expect(find.text('일별 출근 인원'), findsOneWidget);
    expect(find.text('8명'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('프로젝트 상세에서 시작일을 바꾸면 배너 날짜가 바뀐다', (WidgetTester tester) async {
    await _setSize(tester, const Size(1280, 900));
    await _openProjectTab(tester);
    await _openFirstProjectDetail(tester);

    await tester.tap(find.text('변경'));
    await tester.pumpAndSettle();

    expect(find.text('시작일 선택'), findsOneWidget);

    // 월을 8월로 바꿔 저장 → 2026.08.01 (토)
    await tester.tap(find.text('9월'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('8월').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('저장'));
    await tester.pumpAndSettle();

    expect(find.text('2026.08.01 (토)'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('프로젝트를 만들 때 시작일을 고르고, 목록 카드에 그 날짜가 보인다', (WidgetTester tester) async {
    await _setSize(tester, const Size(1280, 900));
    await _openProjectTab(tester);

    await tester.tap(find.text('프로젝트 생성'));
    await tester.pumpAndSettle();

    expect(find.text('새 프로젝트'), findsOneWidget);
    expect(find.text('시작일'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextField, '현장명 *'), '테스트 현장');
    await tester.pumpAndSettle();

    await tester.tap(find.text('생성'));
    await tester.pumpAndSettle();

    expect(find.text('테스트 현장'), findsOneWidget);
    // 시작일 기본값 = 오늘
    expect(find.text('시작 ${_formatDate(DateTime.now())}'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
