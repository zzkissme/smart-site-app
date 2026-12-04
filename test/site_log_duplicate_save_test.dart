// 현장 일지 중복 저장 회귀 테스트
//
// 제보: "일지 저장을 하면 두개가 저장되" — 일지 한 건을 저장하면 현장의 최근 일지
// 목록 · 관리자 화면에 같은 일지가 두 줄로 보였습니다.
//
// 원인: 일지 저장은 Firestore 쓰기를 await 한 **뒤에** 목록에 추가했는데,
//   실시간 구독(daily_logs snapshots)은 쓰기가 기기에 적용되는 즉시 그 일지를
//   이미 목록에 넣어 둡니다. 그래서 `logs.add(log)` 가 같은 일지를 한 번 더 넣어
//   두 줄이 되었습니다. (서버 확인 뒤에는 문서 내용이 그대로라 구독이 다시 불리지
//   않아 다음 변경 전까지 두 줄이 남았습니다.)
//
// 지금은 [upsertSiteLog] 로 id 를 맞춰 넣으므로, 구독이 먼저 넣었든 저장 코드가
// 먼저 넣었든 한 줄만 남습니다. 아래 테스트가 그 순서 두 가지를 모두 확인합니다.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_site_app/main.dart';

/// 테스트용 일지 한 건
SiteLog _log({
  String id = 'log-1727496000000000',
  String projectId = 'p1',
  String memo = '',
  int workerCount = 3,
}) {
  final DateTime day = DateTime(2026, 12, 4);
  return SiteLog(
    id: id,
    projectId: projectId,
    date: day,
    author: '김민수',
    workerCount: workerCount,
    workerNames: const <String>['김민수'],
    memo: memo,
    createdAt: day.add(const Duration(hours: 18)),
  );
}

void main() {
  group('upsertSiteLog', () {
    test('실시간 구독이 먼저 넣어 둔 일지를 저장 코드가 다시 넣어도 한 건이다', () {
      final SiteLog saved = _log(memo: '오후 타설');
      // 구독(daily_logs snapshots)이 서버 문서를 목록에 넣어 둔 상태
      final List<SiteLog> logs = <SiteLog>[saved];

      // 저장 코드가 쓰기를 마친 뒤 같은 일지를 다시 넣음 (예전 logs.add 동작)
      upsertSiteLog(logs, saved);

      expect(logs, hasLength(1));
      expect(logs.single.id, saved.id);
    });

    test('저장 코드가 먼저 넣은 뒤 구독이 같은 일지를 넣어도 한 건이다', () {
      final SiteLog saved = _log(memo: '오전 배근');
      final List<SiteLog> logs = <SiteLog>[];

      upsertSiteLog(logs, saved);
      // 구독이 같은 id 의 문서를 들고 옴 (사진 캐시가 붙은 복사본 등)
      upsertSiteLog(logs, saved.withPhotos(const <SitePhoto>[]));

      expect(logs, hasLength(1));
      expect(logs.single.id, saved.id);
    });

    test('같은 id 는 그 자리에서 새 내용으로 바뀌고, 다른 일지는 뒤에 붙는다', () {
      final List<SiteLog> logs = <SiteLog>[
        _log(id: 'log-a', memo: '첫 번째'),
        _log(id: 'log-b', memo: '두 번째'),
      ];

      upsertSiteLog(logs, _log(id: 'log-b', memo: '두 번째 (수정)'));
      upsertSiteLog(logs, _log(id: 'log-c', memo: '세 번째'));

      expect(
        logs.map((SiteLog l) => l.id),
        <String>['log-a', 'log-b', 'log-c'],
      );
      expect(logs[1].memo, '두 번째 (수정)');
    });
  });

  group('일지 저장 화면', () {
    /// 데모 직원(김민수)으로 [현장 일지] 탭 → 첫 현장(하남 A-2)의 일지 작성 화면
    Future<void> openLogEntry(WidgetTester tester) async {
      await tester.pumpWidget(const SmartSiteApp());
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('demo-employee')));
      await tester.pumpAndSettle();

      await tester.tap(find.text('현장 일지'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('하남 A-2 물류센터 신축').first);
      await tester.pumpAndSettle();

      // 저장 버튼은 화면 아래쪽이라, 목록을 끝까지 내려야 만들어집니다.
      await tester.drag(find.byType(ListView), const Offset(0, -1200));
      await tester.pumpAndSettle();
    }

    /// 저장 버튼 — 화면 아래(MaterialPageRoute 전체 ListView)에 있습니다.
    Finder saveButton() => find.byKey(const Key('site-log-save'));

    testWidgets('저장 버튼을 연달아 두 번 눌러도 일지는 한 건만 저장된다',
        (WidgetTester tester) async {
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(400, 1000);
      addTearDown(tester.view.reset);

      await openLogEntry(tester);

      await tester.enterText(find.byType(TextField).last, '중복 확인 메모');
      await tester.pumpAndSettle();

      final Finder save = saveButton();
      await tester.ensureVisible(save);
      await tester.pumpAndSettle();

      // 연타 — 두 번째 탭은 _saving 가드에 걸려 아무것도 저장하지 않아야 합니다.
      await tester.tap(save);
      await tester.tap(save);
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 300));

      // 최근 일지 목록에 방금 쓴 메모가 한 줄만 나옵니다.
      expect(find.text('중복 확인 메모'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('저장 뒤 이 현장의 최근 일지에 같은 일지가 두 줄로 나오지 않는다',
        (WidgetTester tester) async {
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(400, 1200);
      addTearDown(tester.view.reset);

      await openLogEntry(tester);

      await tester.enterText(find.byType(TextField).last, '두 줄 확인 메모');
      await tester.pumpAndSettle();

      final Finder save = saveButton();
      await tester.ensureVisible(save);
      await tester.pumpAndSettle();
      await tester.tap(save);
      await tester.pumpAndSettle();

      // 저장 직후 목록을 다시 그립니다 — 구독이 먼저 넣은 일지 + 저장 코드가 넣은
      // 일지가 겹치면 여기서 두 줄이 됩니다. (예전 logs.add 동작의 회귀 지점)
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('두 줄 확인 메모'), findsOneWidget);
    });
  });
}
