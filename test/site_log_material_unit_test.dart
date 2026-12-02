// 현장 일지 자재 단위 테스트
//
// · 단위 목록에 '㎡(m²)' 가 없고 'm' 가 있는지
// · 자재 입력의 기본 단위가 '개'인지 (드롭다운 기본값 · 실제 추가 결과)
// · 단위를 그대로 두고 자재를 추가하면 '시멘트 10개' 처럼 '개'로 저장되는지
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_site_app/main.dart';

Future<void> _setSize(WidgetTester tester, Size logicalSize) async {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = logicalSize;
  addTearDown(tester.view.reset);
}

/// 데모 직원(김민수)으로 들어가 [현장 일지] 탭에서 첫 현장의 일지 작성 화면을 엽니다.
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

/// 자재 단위 드롭다운이 화면에 그려질 때까지 스크롤합니다.
Future<DropdownButton<String>> _materialUnitDropdown(
  WidgetTester tester,
) async {
  final Finder dropdown = find.byType(DropdownButton<String>);
  if (dropdown.evaluate().isEmpty) {
    await tester.dragUntilVisible(
      dropdown,
      find.byType(Scrollable).first,
      const Offset(0, -250),
    );
    await tester.pumpAndSettle();
  }
  return tester.widget<DropdownButton<String>>(dropdown);
}

void main() {
  group('자재 단위 목록', () {
    test('기본 단위는 개이고, ㎡ 대신 m 를 쓴다', () {
      expect(kDefaultMaterialUnit, '개');
      expect(kMaterialUnits.first, kDefaultMaterialUnit);
      expect(kMaterialUnits, contains('개'));
      expect(kMaterialUnits, contains('m'));
      expect(kMaterialUnits, isNot(contains('m²')));
      expect(kMaterialUnits, isNot(contains('㎡')));
    });

    test('단위가 중복되지 않는다', () {
      expect(kMaterialUnits.toSet().length, kMaterialUnits.length);
    });
  });

  testWidgets('일지 작성 화면의 자재 단위 기본값은 개, 목록에는 m 만 있고 ㎡ 는 없다',
      (WidgetTester tester) async {
    await _setSize(tester, const Size(420, 1400));
    await _openLogEntry(tester);

    final DropdownButton<String> dropdown = await _materialUnitDropdown(tester);
    final List<String> units =
        dropdown.items!.map((DropdownMenuItem<String> item) => item.value!).toList();

    expect(dropdown.value, '개');
    expect(units, kMaterialUnits);
    expect(units, contains('m'));
    expect(units, isNot(contains('m²')));
    expect(units.where((String unit) => unit == 'm').length, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('단위를 고르지 않고 자재를 추가하면 개 로 들어간다', (WidgetTester tester) async {
    await _setSize(tester, const Size(420, 1400));
    await _openLogEntry(tester);
    await _materialUnitDropdown(tester);

    await tester.enterText(
      find.widgetWithText(TextField, '자재명 (예: 시멘트)'),
      '시멘트',
    );
    await tester.enterText(find.widgetWithText(TextField, '수량 (예: 40)'), '10');
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('자재 추가'));
    await tester.pumpAndSettle();

    expect(find.text('시멘트 10개'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
