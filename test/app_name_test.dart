// 앱 · 웹 표기 이름이 '오늘도 출근' 인지 확인하는 테스트 (2026-12-02 이름 변경)
//
// · MaterialApp.title (브라우저 탭 제목이 되는 값)
// · 로그인 화면의 큰 타이틀
// · 로그인 후 상단 앱바 타이틀 (부제 '현장 · 인력 관리' 는 그대로)
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_site_app/main.dart';

void main() {
  testWidgets('앱 이름은 오늘도 출근 — MaterialApp.title · 로그인 화면 · 앱바',
      (WidgetTester tester) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(400, 1000);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const SmartSiteApp());
    await tester.pumpAndSettle();

    // 1) 브라우저 탭 제목이 되는 MaterialApp.title
    final MaterialApp app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.title, '오늘도 출근');

    // 2) 로그인 화면 타이틀 + 부제
    expect(find.text('오늘도 출근'), findsOneWidget);
    expect(find.text('현장 · 인력 관리'), findsOneWidget);
    expect(find.text('스마트 사이트'), findsNothing);

    // 3) 데모 직원으로 들어가면 상단 앱바 타이틀도 '오늘도 출근'
    await tester.tap(find.byKey(const Key('demo-employee')));
    await tester.pumpAndSettle();

    expect(find.text('오늘도 출근'), findsOneWidget);
    expect(find.text('현장 · 인력 관리'), findsOneWidget);
    expect(find.text('스마트 사이트'), findsNothing);
  });
}
