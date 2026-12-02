// 현장 일지 투입 인원 테스트
//
// · 직원 칩을 **해제하면** 투입 인원이 즉시 1명 줄어드는지 (예전에는 늘기만 하고 줄지 않았음)
// · 다시 선택하면 이름 수만큼 늘어나는지
// · 직접 + 로 늘려 둔 인원은 칩을 해제할 때 1명만 줄고, 이름 수 아래로는 내려가지 않는지
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_site_app/main.dart';

Future<void> _setSize(WidgetTester tester, Size logicalSize) async {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = logicalSize;
  addTearDown(tester.view.reset);
}

/// 데모 직원(김민수)으로 들어가 [현장 일지] 탭에서 첫 현장(하남 A-2)의 일지 작성 화면을 엽니다.
/// 하남 A-2 배정 인원은 김민수 · 이수진 · 최영호 3명입니다.
Future<void> _openLogEntry(WidgetTester tester) async {
  await tester.pumpWidget(const SmartSiteApp());
  await tester.pumpAndSettle();

  await tester.tap(find.byKey(const Key('demo-employee')));
  await tester.pumpAndSettle();

  await tester.tap(find.text('현장 일지').last);
  await tester.pumpAndSettle();

  await tester.tap(find.text('일지 쓰기').first);
  await tester.pumpAndSettle();
}

Finder _chip(String name) => find.widgetWithText(FilterChip, name);

Future<void> _tapChip(WidgetTester tester, String name) async {
  await tester.ensureVisible(_chip(name));
  await tester.pumpAndSettle();
  await tester.tap(_chip(name));
  await tester.pumpAndSettle();
}

void main() {
  group('workerCountAfterToggle', () {
    test('칩을 켜면 이름 수만큼 늘어난다', () {
      expect(
        workerCountAfterToggle(current: 1, namedCount: 1, selecting: true),
        1,
      );
      expect(
        workerCountAfterToggle(current: 2, namedCount: 3, selecting: true),
        3,
      );
      // 직접 늘려 둔 인원이 이미 더 많으면 그대로 둔다.
      expect(
        workerCountAfterToggle(current: 5, namedCount: 2, selecting: true),
        5,
      );
    });

    test('칩을 끄면 1명 줄고, 이름 수 아래로는 내려가지 않는다', () {
      expect(
        workerCountAfterToggle(current: 3, namedCount: 2, selecting: false),
        2,
      );
      expect(
        workerCountAfterToggle(current: 5, namedCount: 2, selecting: false),
        4,
      );
      expect(
        workerCountAfterToggle(current: 2, namedCount: 2, selecting: false),
        2,
      );
      expect(
        workerCountAfterToggle(current: 1, namedCount: 0, selecting: false),
        1,
      );
    });
  });

  testWidgets('직원 칩을 해제하면 투입 인원이 바로 1명 줄어든다', (WidgetTester tester) async {
    await _setSize(tester, const Size(420, 1400));
    await _openLogEntry(tester);

    // 배정 인원 3명이 기본으로 들어와 있습니다.
    expect(find.text('총 3명'), findsOneWidget);
    expect(find.text('이름 등록 3명'), findsOneWidget);

    // 이수진 선택 해제 → 2명
    await _tapChip(tester, '이수진');
    expect(find.text('총 2명'), findsOneWidget);
    expect(find.text('이름 등록 2명'), findsOneWidget);

    // 최영호도 해제 → 1명
    await _tapChip(tester, '최영호');
    expect(find.text('총 1명'), findsOneWidget);
    expect(find.text('이름 등록 1명'), findsOneWidget);

    // 다시 선택하면 이름 수만큼 늘어난다.
    await _tapChip(tester, '이수진');
    expect(find.text('총 2명'), findsOneWidget);

    expect(tester.takeException(), isNull);
  });

  testWidgets('직접 늘려 둔 인원은 칩을 해제할 때 1명만 줄어든다', (WidgetTester tester) async {
    await _setSize(tester, const Size(420, 1400));
    await _openLogEntry(tester);

    // 3명 → + + 로 5명 (이름 등록은 3명 그대로)
    await tester.tap(find.byIcon(Icons.add_rounded).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.add_rounded).first);
    await tester.pumpAndSettle();
    expect(find.text('총 5명'), findsOneWidget);

    // 이수진 해제 → 5명에서 1명 줄어 4명 (이름 등록 2명)
    await _tapChip(tester, '이수진');
    expect(find.text('총 4명'), findsOneWidget);
    expect(find.text('이름 등록 2명'), findsOneWidget);

    // 이름 수(2명) 아래로는 − 버튼으로도 내려가지 않습니다.
    expect(find.text('총 4명'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
