// 하단 광고 배너 자리(lib/ad_banner.dart) 테스트
//
// - 직원 모드 · 관리자 모드에서 AdBannerSlot 이 하단 NavigationBar 바로 아래(화면 맨 밑)에 보이는지
// - 360dp 휴대폰 폭에서도 오버플로 없이 그려지는지 (글자는 줄어들되 높이는 유지)
// - 광고 ID 가 없을 때(미리보기) / 있을 때 / 직접 제휴 배너 / 미리보기 끔 의 동작 차이
// - 로그인 · 가입 화면에는 배너를 넣지 않는지
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_site_app/ad_banner.dart';
import 'package:smart_site_app/main.dart';

const String kPreviewCaption = '광고 배너 영역 · 웹(AdSense) / 앱(AdMob) 연동 자리';

Future<void> _setSize(WidgetTester tester, Size logicalSize) async {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = logicalSize;
  addTearDown(tester.view.reset);
}

/// 광고 배너만 단독으로 띄우는 최소 화면 (높이·오버플로 확인용)
Future<void> _pumpSlot(
  WidgetTester tester,
  AdConfig config, {
  Size size = const Size(360, 800),
}) async {
  await _setSize(tester, size);
  await tester.pumpWidget(
    MaterialApp(
      theme: buildAppTheme(),
      home: Scaffold(
        body: const SizedBox.expand(),
        bottomNavigationBar: AdBannerSlot(config: config),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('배너 자리 — 화면 배치', () {
    testWidgets('로그인 화면에는 광고 배너가 없다', (WidgetTester tester) async {
      await _setSize(tester, const Size(360, 800));
      await tester.pumpWidget(const SmartSiteApp());
      await tester.pumpAndSettle();

      // 로그인 화면이 먼저 열리고, 광고 자리는 메인 화면(앱 셸)에만 붙습니다.
      expect(find.text('이메일로 로그인'), findsOneWidget);
      expect(find.byType(AdBannerSlot), findsNothing);
      expect(find.text(kPreviewCaption), findsNothing);
    });

    testWidgets('직원 모드 — NavigationBar 바로 아래(화면 맨 밑)에 보인다', (WidgetTester tester) async {
      await _setSize(tester, const Size(360, 800));
      await tester.pumpWidget(const SmartSiteApp());
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('demo-employee')));
      await tester.pumpAndSettle();

      expect(find.byType(AdBannerSlot), findsOneWidget);
      expect(find.text(kPreviewCaption), findsOneWidget);
      expect(find.text('AD'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // 배너는 NavigationBar 아래(화면 맨 밑)에 붙어 있어야 합니다.
      final Rect banner = tester.getRect(find.byType(AdBannerSlot));
      final Rect navBar = tester.getRect(find.byType(NavigationBar));
      expect(navBar.bottom, lessThanOrEqualTo(banner.top + 0.5));
      expect(banner.bottom, closeTo(800, 0.5)); // 화면 맨 아래는 배너
      // 표준 모바일 배너 높이(52dp) + 위아래 여백 6dp 씩
      expect(banner.height, closeTo(kAdBannerHeight + 12, 1));
    });

    testWidgets('관리자 모드 — 모드를 바꾸고 탭을 옮겨도 같은 자리를 지킨다',
        (WidgetTester tester) async {
      await _setSize(tester, const Size(360, 640));
      await tester.pumpWidget(const SmartSiteApp());
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(const Key('demo-owner')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('demo-owner')));
      await tester.pumpAndSettle();

      // 관리자 모드로 전환
      await tester.tap(find.text('관리자 모드'));
      await tester.pumpAndSettle();

      for (final String tab in <String>['대시보드', '직원 출근', '프로젝트']) {
        await tester.tap(find.text(tab));
        await tester.pumpAndSettle();

        expect(find.byType(AdBannerSlot), findsOneWidget,
            reason: '$tab 탭에서도 배너 자리가 보여야 합니다');
        expect(find.text(kPreviewCaption), findsOneWidget);
        expect(tester.takeException(), isNull, reason: '$tab 탭 오버플로');
      }

      final Rect banner = tester.getRect(find.byType(AdBannerSlot));
      final Rect navBar = tester.getRect(find.byType(NavigationBar));
      expect(navBar.bottom, lessThanOrEqualTo(banner.top + 0.5));
      expect(banner.bottom, closeTo(640, 0.5)); // 화면 맨 아래는 그대로 광고 배너
    });

    testWidgets('아이폰 홈 바 여백 — 배너가 화면 맨 밑에서 여백을 이어받는다',
        (WidgetTester tester) async {
      await _setSize(tester, const Size(390, 844));
      tester.view.padding = const FakeViewPadding(bottom: 34);
      addTearDown(tester.view.resetPadding);

      await tester.pumpWidget(const SmartSiteApp());
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('demo-employee')));
      await tester.pumpAndSettle();

      final Rect banner = tester.getRect(find.byType(AdBannerSlot));
      final Rect navBar = tester.getRect(find.byType(NavigationBar));
      // 탭이 위, 배너가 아래 — 배너가 홈 바 여백(34dp)을 이어받아 그 위에서 끝납니다.
      expect(navBar.bottom, lessThanOrEqualTo(banner.top + 0.5));
      expect(banner.bottom, closeTo(844 - 34, 1));
      expect(tester.takeException(), isNull);
    });

    testWidgets('좁은 폭(320x568)에서도 높이를 지키고 오버플로가 없다', (WidgetTester tester) async {
      await _pumpSlot(tester, AdConfig.current, size: const Size(320, 568));

      expect(find.text(kPreviewCaption), findsOneWidget);
      expect(tester.takeException(), isNull);

      final Rect banner = tester.getRect(find.byType(AdBannerSlot));
      expect(banner.height, closeTo(kAdBannerHeight + 12, 1));
      // 글자가 배너 밖으로 넘치지 않아야 합니다.
      final Rect text = tester.getRect(find.text(kPreviewCaption));
      expect(text.left, greaterThanOrEqualTo(banner.left));
      expect(text.right, lessThanOrEqualTo(banner.right));
    });

    testWidgets('글자 크기를 키워도 배너 높이는 그대로다', (WidgetTester tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await _pumpSlot(tester, AdConfig.current);
      expect(tester.takeException(), isNull);
      expect(
        tester.getRect(find.byType(AdBannerSlot)).height,
        closeTo(kAdBannerHeight + 12, 1),
      );
    });
  });

  group('배너 자리 — 설정에 따른 동작', () {
    testWidgets('광고 ID 가 없으면 미리보기(AD 배지 + 연동 자리 문구)를 그린다',
        (WidgetTester tester) async {
      await _pumpSlot(tester, const AdConfig());

      expect(find.text('AD'), findsOneWidget);
      expect(find.text(kPreviewCaption), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('AdSense ID 를 넣으면 연결됨 문구로 바뀐다', (WidgetTester tester) async {
      await _pumpSlot(
        tester,
        const AdConfig(
          webAdsenseClient: 'ca-pub-1234567890123456',
          webAdsenseSlot: '1234567890',
        ),
      );

      expect(find.text('광고 배너 영역 · AdSense 광고 단위 연결됨'), findsOneWidget);
      expect(find.text(kPreviewCaption), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('AdMob ID 만 넣어도 연결됨 문구로 바뀐다', (WidgetTester tester) async {
      await _pumpSlot(
        tester,
        const AdConfig(androidAdMobBannerUnitId: 'ca-app-pub-1/2'),
      );

      expect(find.text('광고 배너 영역 · AdMob 배너 연결됨'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('직접 제휴 배너가 설정되면 미리보기보다 먼저 보인다', (WidgetTester tester) async {
      await _pumpSlot(
        tester,
        const AdConfig(
          directBanner: DirectAdBanner(
            headline: '철근 · 자재 견적 비교',
            subline: '건설 자재 최저가 견적 받기',
          ),
        ),
      );

      expect(find.text('철근 · 자재 견적 비교'), findsOneWidget);
      expect(find.text('건설 자재 최저가 견적 받기'), findsOneWidget);
      expect(find.text(kPreviewCaption), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('미리보기를 끄고 ID 도 없으면 배너 자체를 그리지 않는다', (WidgetTester tester) async {
      await _pumpSlot(tester, const AdConfig(showPlaceholder: false));

      expect(find.byType(AdBannerSlot), findsOneWidget); // 위젯은 있으나
      expect(find.text('AD'), findsNothing); // 내용(자리)은 없습니다
      expect(find.text(kPreviewCaption), findsNothing);
      expect(
        tester.getSize(find.byType(AdBannerSlot)).height,
        0,
        reason: '자리도 차지하지 않아야 합니다',
      );
    });
  });

  group('AdConfig 판정', () {
    test('ID 가 모두 비면 어느 채널도 설정되지 않은 것으로 본다', () {
      expect(const AdConfig().hasWebAdsense, isFalse);
      expect(const AdConfig().hasMobileAdMob, isFalse);
      expect(const AdConfig().hasAnyAdId, isFalse);
      expect(const AdConfig().directBanner.isReady, isFalse);
    });

    test('AdSense 는 계정 ID 와 광고 단위 ID 가 모두 있어야 설정으로 본다', () {
      expect(
        const AdConfig(webAdsenseClient: 'ca-pub-1').hasWebAdsense,
        isFalse,
      );
      expect(
        const AdConfig(webAdsenseSlot: '9').hasWebAdsense,
        isFalse,
      );
      expect(
        const AdConfig(webAdsenseClient: 'ca-pub-1', webAdsenseSlot: '9')
            .hasWebAdsense,
        isTrue,
      );
    });

    test('배포 설정(AdConfig.current)은 아직 미리보기 상태다', () {
      // 실제 광고 ID 를 넣는 순간 이 테스트가 실패합니다 —
      // 그때는 이 기대값을 함께 바꿔 주세요. (미리보기 문구가 사라지는 것이 정상)
      expect(AdConfig.current.hasAnyAdId, isFalse);
      expect(AdConfig.current.directBanner.isReady, isFalse);
      expect(AdConfig.current.showPlaceholder, isTrue);
      expect(AdConfig.current.height, kAdBannerHeight);
    });
  });
}
