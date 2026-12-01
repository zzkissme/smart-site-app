// 관리자 대시보드 개편 테스트
//
// · 상단 요약에 '총 인원' · '작업 일수'가 맨 앞에 보이는지
// · 그 아래 '일별 인원투입현황'이 날짜별 큰 N명 배지로 보이는지
// · 하단 '자재 사용내역' 과 '현장 사진' 이 보이고 사진이 크게 보기로 열리는지
// · 프로젝트 필터(전체 / 현장별)를 고르면 모든 숫자·목록이 그 현장 기준으로 바뀌는지
// · 좁은 휴대폰 폭(360dp)에서 끝까지 스크롤해도 오버플로가 없는지
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_site_app/main.dart';

Future<void> _openDashboard(WidgetTester tester) async {
  await tester.pumpWidget(const SmartSiteApp());
  await tester.pumpAndSettle();

  await tester.tap(find.byKey(const Key('demo-owner')));
  await tester.pumpAndSettle();
}

Future<void> _setSize(WidgetTester tester, Size logicalSize) async {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = logicalSize;
  addTearDown(tester.view.reset);
}

/// 요약 카드 안의 큰 숫자
Finder _summaryValue(String key, String value) => find.descendant(
      of: find.byKey(Key(key)),
      matching: find.text(value),
    );

/// 데모 일지는 오늘을 기준으로 만들어지므로 날짜도 실행 시각 기준으로 계산합니다.
DateTime _today() {
  final DateTime now = DateTime.now();
  return DateTime(now.year, now.month, now.day);
}

Finder _dayCard(DateTime day) => find.byKey(
      Key('dashboard-day-${day.year}-${day.month}-${day.day}'),
    );

String _koreanDate(DateTime date) =>
    '${date.year}년 ${date.month}월 ${date.day}일 '
    '(${const <String>['월', '화', '수', '목', '금', '토', '일'][date.weekday - 1]})';

void main() {
  testWidgets('대시보드가 총 인원·작업 일수 → 일별 인원투입현황 → 자재 → 사진 순서로 보인다',
      (WidgetTester tester) async {
    await _setSize(tester, const Size(430, 3000));
    await _openDashboard(tester);

    final DateTime today = _today();

    // ── ① 상단 요약 ───────────────────────────────────────────────────
    expect(find.text('총 인원'), findsOneWidget);
    expect(find.text('작업 일수'), findsOneWidget);
    // 시드 일지의 작업자 4명 (김민수 · 박지훈 · 이수진 · 최영호)
    expect(_summaryValue('dashboard-summary-workers', '4'), findsOneWidget);
    // 일지가 기록된 날: 오늘 · 어제 · 그저께 · 5일 전 = 4일
    expect(_summaryValue('dashboard-summary-days', '4'), findsOneWidget);
    expect(find.textContaining('오늘 출근 3명'), findsOneWidget);

    // ── ② 일별 인원투입현황 ──────────────────────────────────────────
    expect(find.text('일별 인원투입현황'), findsOneWidget);
    // 오늘은 하남(8명) + 판교(4명) = 12명
    expect(
      find.descendant(of: _dayCard(today), matching: find.text('12명')),
      findsOneWidget,
    );
    // 하루에 여러 현장이면 현장별 인원 칩이 함께 보입니다.
    expect(
      find.descendant(of: _dayCard(today), matching: find.text('8명')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: _dayCard(today.subtract(const Duration(days: 1))),
        matching: find.text('7명'),
      ),
      findsWidgets,
      reason: '어제는 큰 7명 배지와 현장 칩에 함께 보입니다',
    );
    expect(
      find.descendant(
        of: _dayCard(today.subtract(const Duration(days: 2))),
        matching: find.text('3명'),
      ),
      findsWidgets,
    );
    expect(find.text('오늘'), findsOneWidget);
    expect(find.textContaining('하남 A-2 물류센터 신축'), findsWidgets);

    // ── ③ 자재 사용내역 ──────────────────────────────────────────────
    expect(find.text('자재 사용내역'), findsOneWidget);
    // 품목별 합계 — 시멘트 40포 + 28포 = 68포, 철근 12톤 + 4톤 = 16톤
    expect(find.text('68포'), findsOneWidget);
    expect(find.text('16톤'), findsOneWidget);
    expect(find.text('전선 300m'), findsOneWidget);

    // ── ④ 현장 사진 ──────────────────────────────────────────────────
    expect(find.text('현장 사진'), findsOneWidget);
    expect(find.text('9장'), findsOneWidget);
    expect(find.byType(PhotoThumb), findsNWidgets(9));

    expect(tester.takeException(), isNull);
  });

  testWidgets('프로젝트 필터를 고르면 총 인원·작업 일수·자재·사진이 그 현장 기준으로 바뀐다',
      (WidgetTester tester) async {
    // 칩이 모두 한 화면에 보이도록 넓게 그립니다. (좁은 폭은 아래 테스트에서 확인)
    await _setSize(tester, const Size(900, 3000));
    await _openDashboard(tester);

    await tester.tap(find.byKey(const Key('dashboard-filter-p2')));
    await tester.pumpAndSettle();

    // 성남 판교 근생 신축 — 일지 2건, 작업자 3명(김민수 · 박지훈 · 최영호), 작업 2일
    expect(_summaryValue('dashboard-summary-workers', '3'), findsOneWidget);
    expect(_summaryValue('dashboard-summary-days', '2'), findsOneWidget);

    // 오늘 이 현장 투입 4명 한 줄만 남습니다. (하남 8명 줄은 사라집니다)
    final DateTime today = _today();
    expect(
      find.descendant(of: _dayCard(today), matching: find.text('4명')),
      findsOneWidget,
    );
    expect(find.text('12명'), findsNothing);
    expect(find.text('8명'), findsNothing);
    expect(_dayCard(today.subtract(const Duration(days: 1))), findsNothing);

    // 자재·사진도 이 현장 것만 — 시멘트(하남)는 빠지고 목재 25장이 남습니다.
    expect(find.text('68포'), findsNothing);
    expect(find.text('25장'), findsOneWidget);
    expect(find.text('4장'), findsOneWidget);
    expect(find.byType(PhotoThumb), findsNWidgets(4));

    expect(tester.takeException(), isNull);
  });

  testWidgets('일별 인원투입현황의 날짜를 누르면 그날 일지 상세가 열린다', (WidgetTester tester) async {
    await _setSize(tester, const Size(430, 3000));
    await _openDashboard(tester);

    // 어제는 일지가 한 건뿐이라 바로 상세가 열립니다.
    final DateTime yesterday = _today().subtract(const Duration(days: 1));
    await tester.tap(find.text(_koreanDate(yesterday)));
    await tester.pumpAndSettle();

    expect(find.text('투입 인원'), findsOneWidget);
    expect(find.text('자재 사용내역'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('현장 사진을 누르면 크게 보기 다이얼로그가 열린다', (WidgetTester tester) async {
    await _setSize(tester, const Size(430, 3000));
    await _openDashboard(tester);

    await tester.tap(find.byType(PhotoThumb).first);
    await tester.pumpAndSettle();

    expect(find.byType(InteractiveViewer), findsOneWidget);
    expect(find.text('닫기'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('좁은 폭(360x800)에서 대시보드를 끝까지 스크롤해도 오버플로가 없다',
      (WidgetTester tester) async {
    await _setSize(tester, const Size(360, 800));
    await _openDashboard(tester);

    expect(find.text('총 인원'), findsOneWidget);
    expect(find.text('작업 일수'), findsOneWidget);
    expect(tester.takeException(), isNull);

    final Finder scrollable = find.byType(Scrollable).first;
    const List<String> stops = <String>[
      '일별 인원투입현황',
      '자재 사용내역',
      '현장 사진',
      '오늘 직원별 출근 현황',
    ];
    for (final String stop in stops) {
      await tester.scrollUntilVisible(find.text(stop), 250, scrollable: scrollable);
      await tester.pumpAndSettle();
      expect(find.text(stop), findsOneWidget);
      expect(tester.takeException(), isNull, reason: '‘$stop’ 근처에서 오버플로가 없어야 합니다');
    }
  });

  test('자재 사용내역은 품목·단위별로 더하고 처음 나온 순서를 지킨다', () {
    final DateTime today = DateTime(2026, 12, 2);
    final List<SiteLog> logs = <SiteLog>[
      SiteLog(
        id: 'l1',
        projectId: 'p1',
        date: today,
        author: '김민수',
        workerCount: 3,
        createdAt: today,
        materials: const <MaterialUsage>[
          MaterialUsage(name: '시멘트', quantity: 40, unit: '포'),
          MaterialUsage(name: '철근', quantity: 1.2, unit: '톤'),
        ],
      ),
      SiteLog(
        id: 'l2',
        projectId: 'p1',
        date: today,
        author: '이수진',
        workerCount: 2,
        createdAt: today,
        materials: const <MaterialUsage>[
          MaterialUsage(name: '시멘트', quantity: 28, unit: '포'),
          MaterialUsage(name: '모래', quantity: 3.5, unit: '톤'),
        ],
      ),
    ];

    final List<MaterialSummary> summary = summarizeMaterials(logs);
    expect(
      summary.map((MaterialSummary m) => m.label).toList(),
      <String>['시멘트 68포', '철근 1.2톤', '모래 3.5톤'],
    );
    expect(workerNamesOfLogs(logs).length, 2);
    expect(workDayCountOfLogs(logs), 1);
  });
}
