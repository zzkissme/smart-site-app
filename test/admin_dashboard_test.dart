// 관리자 대시보드 개편 테스트 (프로젝트별 일별 인원 · 프로젝트별 자재 통합)
//
// · 상단 요약에 '총 투입인원' · '작업 일수'가 맨 앞에 보이는지
// · '일별 인원투입현황'이 프로젝트 카드별로 묶이고, 카드 안에 그 프로젝트의
//   날짜별 인원(12월 2일 (수) · 8명)이 이름 없이 한 줄로 보이는지
// · 카드 요약이 '작업 N일 · 총 N명'이고 '일지 N건'은 빠졌는지
// · '자재 사용내역'이 프로젝트별 블록 하나씩으로 합산되어 보이는지
// · '현장 사진' 과 '오늘 직원별 출근 현황' 이 그대로 남아 있는지
// · 프로젝트 필터(전체 / 현장별)를 고르면 그 프로젝트 카드만 남는지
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

const List<String> _weekdays = <String>['월', '화', '수', '목', '금', '토', '일'];

/// 대시보드 날짜 줄의 짧은 표기 — '12월 2일 (수)'
String _compactDate(DateTime date) {
  final String body =
      '${date.month}월 ${date.day}일 (${_weekdays[date.weekday - 1]})';
  return date.year == DateTime.now().year ? body : '${date.year}년 $body';
}

Finder _projectCard(String projectId) =>
    find.byKey(Key('dashboard-project-$projectId'));

Finder _projectDayRow(String projectId, DateTime day) => find.byKey(
      Key('dashboard-project-day-$projectId-'
          '${day.year}-${day.month}-${day.day}'),
    );

Finder _materialCard(String projectId) =>
    find.byKey(Key('dashboard-material-$projectId'));

void main() {
  testWidgets('대시보드가 총 인원·작업 일수 → 프로젝트별 일별 인원 → 자재 → 사진 순서로 보인다',
      (WidgetTester tester) async {
    await _setSize(tester, const Size(430, 3000));
    await _openDashboard(tester);

    final DateTime today = _today();
    final DateTime yesterday = today.subtract(const Duration(days: 1));
    final DateTime twoDaysAgo = today.subtract(const Duration(days: 2));

    // ── ① 상단 요약 ───────────────────────────────────────────────────
    expect(find.text('총 투입인원'), findsOneWidget);
    expect(find.text('작업 일수'), findsOneWidget);
    // 일자별 인원 배지의 합 — 하남 8+7=15, 판교 4+3=7, 서초 2 → 24명.
    // (예전에는 고유 이름 4명을 세서 일지 숫자와 달랐습니다)
    expect(_summaryValue('dashboard-summary-workers', '24'), findsOneWidget);
    // 일지가 기록된 날: 오늘 · 어제 · 그저께 · 5일 전 = 4일
    expect(_summaryValue('dashboard-summary-days', '4'), findsOneWidget);
    expect(find.textContaining('오늘 출근 3명'), findsOneWidget);

    // ── ② 일별 인원투입현황 — 프로젝트 카드별 ────────────────────────
    expect(find.text('일별 인원투입현황'), findsOneWidget);

    // 하남 A-2 물류센터 신축 카드 — 요약 + 오늘/어제 일별 인원
    final Finder hannam = _projectCard('p1');
    expect(hannam, findsOneWidget);
    expect(
      find.descendant(of: hannam, matching: find.text('하남 A-2 물류센터 신축')),
      findsOneWidget,
    );
    // 카드 요약: '일지 N건' 없이 작업 일수 · 총 투입인원(8+7=15명)만
    expect(
      find.descendant(of: hannam, matching: find.text('작업 2일 · 총 15명')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: hannam, matching: find.textContaining('일지 2건')),
      findsNothing,
    );
    // 오늘 8명 · 어제 7명이 이 카드 안의 날짜 줄에 보입니다.
    expect(
      find.descendant(
        of: _projectDayRow('p1', today),
        matching: find.text('8명'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: _projectDayRow('p1', today),
        matching: find.text(_compactDate(today)),
      ),
      findsOneWidget,
    );
    // 날짜 줄에는 인원 이름이 더 이상 붙지 않습니다. (날짜 + 인원 배지 한 줄)
    expect(
      find.descendant(
        of: _projectDayRow('p1', today),
        matching: find.textContaining('이수진'),
      ),
      findsNothing,
    );
    expect(
      find.descendant(
        of: _projectDayRow('p1', yesterday),
        matching: find.textContaining('김민수'),
      ),
      findsNothing,
    );
    expect(
      find.descendant(
        of: _projectDayRow('p1', yesterday),
        matching: find.text('7명'),
      ),
      findsOneWidget,
    );
    expect(find.text(_compactDate(yesterday)), findsOneWidget);

    // 성남 판교 근생 신축 카드 — 오늘 4명 · 그저께 3명 → 총 7명
    final Finder gyeongsan = _projectCard('p2');
    expect(gyeongsan, findsOneWidget);
    expect(
      find.descendant(of: gyeongsan, matching: find.text('작업 2일 · 총 7명')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: _projectDayRow('p2', today),
        matching: find.text('4명'),
      ),
      findsOneWidget,
    );
    // 서울 서초 오피스 리모델링 — 5일 전 2명 → 총 2명
    expect(
      find.descendant(
        of: _projectCard('p3'),
        matching: find.text('작업 1일 · 총 2명'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: _projectDayRow('p2', twoDaysAgo),
        matching: find.text('3명'),
      ),
      findsOneWidget,
    );
    // 날짜 칩이 카드마다 따로 있으므로 '오늘' 표시도 카드 수만큼 보입니다.
    expect(find.text('오늘'), findsNWidgets(2));

    // ── ③ 자재 사용내역 — 프로젝트별 한 블록 ─────────────────────────
    expect(find.text('자재 사용내역'), findsOneWidget);
    // 하남: 시멘트 40+28=68포 · 철근 12톤 · 합판 30장 · 모래 3.5톤
    final Finder hannamMaterials = _materialCard('p1');
    expect(hannamMaterials, findsOneWidget);
    expect(
      find.descendant(of: hannamMaterials, matching: find.text('68포')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: hannamMaterials, matching: find.text('12톤')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: hannamMaterials, matching: find.text('30장')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: hannamMaterials, matching: find.text('3.5톤')),
      findsOneWidget,
    );
    // 판교: 목재 25장 · 못 5kg · 레미콘 6대 · 철근 4톤
    final Finder gyeongsanMaterials = _materialCard('p2');
    expect(
      find.descendant(of: gyeongsanMaterials, matching: find.text('25장')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: gyeongsanMaterials, matching: find.text('6대')),
      findsOneWidget,
    );
    // 같은 철근이라도 프로젝트별로 따로 합산됩니다. (하남 12톤 · 판교 4톤)
    expect(
      find.descendant(of: gyeongsanMaterials, matching: find.text('4톤')),
      findsOneWidget,
    );
    // 서초: 전선 300m
    expect(
      find.descendant(of: _materialCard('p3'), matching: find.text('300m')),
      findsOneWidget,
    );
    // 전체 합산(16톤)은 더 이상 쓰지 않습니다.
    expect(find.text('16톤'), findsNothing);

    // ── ④ 현장 사진 ──────────────────────────────────────────────────
    expect(find.text('현장 사진'), findsOneWidget);
    expect(find.text('9장'), findsOneWidget);
    expect(find.byType(PhotoThumb), findsNWidgets(9));

    // ── ⑤ 오늘 직원별 출근 현황 ──────────────────────────────────────
    expect(find.text('오늘 직원별 출근 현황'), findsOneWidget);

    expect(tester.takeException(), isNull);
  });

  testWidgets('프로젝트 필터를 고르면 그 프로젝트 카드·자재·사진만 남는다',
      (WidgetTester tester) async {
    // 칩이 모두 한 화면에 보이도록 넓게 그립니다. (좁은 폭은 아래 테스트에서 확인)
    await _setSize(tester, const Size(900, 3000));
    await _openDashboard(tester);

    await tester.tap(find.byKey(const Key('dashboard-filter-p2')));
    await tester.pumpAndSettle();

    // 성남 판교 근생 신축 — 작업 2일, 오늘 4명 + 그저께 3명 = 총 7명
    expect(_summaryValue('dashboard-summary-workers', '7'), findsOneWidget);
    expect(_summaryValue('dashboard-summary-days', '2'), findsOneWidget);

    // 인원투입현황에는 판교 카드만, 카드 요약도 총 7명
    final DateTime today = _today();
    expect(_projectCard('p2'), findsOneWidget);
    expect(_projectCard('p1'), findsNothing);
    expect(_projectCard('p3'), findsNothing);
    expect(
      find.descendant(
        of: _projectCard('p2'),
        matching: find.text('작업 2일 · 총 7명'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: _projectDayRow('p2', today),
        matching: find.text('4명'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: _projectDayRow('p2', today.subtract(const Duration(days: 1))),
        matching: find.text('7명'),
      ),
      findsNothing,
    );

    // 자재·사진도 이 현장 것만 — 하남의 시멘트 68포는 빠지고 목재 25장이 남습니다.
    expect(_materialCard('p2'), findsOneWidget);
    expect(_materialCard('p1'), findsNothing);
    expect(find.text('68포'), findsNothing);
    expect(
      find.descendant(of: _materialCard('p2'), matching: find.text('25장')),
      findsOneWidget,
    );
    expect(find.byType(PhotoThumb), findsNWidgets(4));

    expect(tester.takeException(), isNull);
  });

  testWidgets('프로젝트 카드의 날짜 줄을 누르면 그 프로젝트·그날 일지 상세가 열린다',
      (WidgetTester tester) async {
    await _setSize(tester, const Size(430, 3000));
    await _openDashboard(tester);

    // 어제는 하남 현장 일지 한 건뿐이라 바로 상세가 열립니다.
    final DateTime yesterday = _today().subtract(const Duration(days: 1));
    await tester.tap(_projectDayRow('p1', yesterday));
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

    expect(find.text('총 투입인원'), findsOneWidget);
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
        projectId: 'p2',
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

    // 한 프로젝트 안에서만 합산합니다.
    final List<MaterialSummary> p1Summary =
        summarizeMaterials(logs.where((SiteLog l) => l.projectId == 'p1').toList());
    expect(
      p1Summary.map((MaterialSummary m) => m.label).toList(),
      <String>['시멘트 40포', '철근 1.2톤'],
    );

    final List<MaterialSummary> p2Summary =
        summarizeMaterials(logs.where((SiteLog l) => l.projectId == 'p2').toList());
    expect(
      p2Summary.map((MaterialSummary m) => m.label).toList(),
      <String>['시멘트 28포', '모래 3.5톤'],
    );

    // 같은 현장 안의 여러 일지는 더합니다.
    final List<MaterialSummary> merged = summarizeMaterials(<SiteLog>[
      logs.first,
      SiteLog(
        id: 'l3',
        projectId: 'p1',
        date: today,
        author: '최영호',
        workerCount: 1,
        createdAt: today,
        materials: const <MaterialUsage>[
          MaterialUsage(name: '시멘트', quantity: 28, unit: '포'),
        ],
      ),
    ]);
    expect(merged.first.label, '시멘트 68포');

    // 일자별 인원의 합만 셉니다 — 8 + 7 = 15명 (배정 인원만 있는 오늘 줄은 제외)
    final List<DailyWorkforce> days = <DailyWorkforce>[
      DailyWorkforce(
        day: today,
        names: const <String>['이수진', '박지훈', '최영호'],
        logCount: 1,
        reportedWorkerCount: 8,
        hasLog: true,
      ),
      DailyWorkforce(
        day: today.subtract(const Duration(days: 1)),
        names: const <String>['김민수', '이수진'],
        logCount: 1,
        reportedWorkerCount: 7,
        hasLog: true,
      ),
      DailyWorkforce(
        day: today,
        names: const <String>['김민수', '박지훈'],
        logCount: 0,
        reportedWorkerCount: 0,
        hasLog: false,
      ),
    ];
    expect(totalWorkerCountOfDays(days), 15);
    expect(workDayCountOfLogs(logs), 1);
  });
}
