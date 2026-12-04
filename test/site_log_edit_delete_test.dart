// 현장 일지 수정 · 삭제 회귀 테스트
//
// 요청: "일지 수정 삭제 기능 만들어줘"
//
// · 수정 — 기존 일지의 날짜 · 투입 인원 · 자재 · 사진 · 작업 내용을 불러와 고치고,
//   같은 일지 id 의 문서(와 바뀐 사진 문서)만 갱신해야 합니다.
//   작성자 · 작성 시각은 그대로 두고, 목록 건수도 늘지 않아야 합니다.
// · 삭제 — 확인 대화상자를 거친 뒤에만 지우고, 로컬 목록에서 빼면 현장 카드의
//   `일지 N건` · 대시보드 합계(총 투입인원 · 자재 · 사진)도 함께 줄어야 합니다.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_site_app/main.dart';

/// 인메모리(데모 · 테스트) 모드의 업체 하나 — 사업자 계정으로 로그인한 상태
Future<AppState> _signedInState() async {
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
  return state;
}

SiteLog _addLog(
  AppState state,
  String projectId, {
  int workerCount = 3,
  List<SitePhoto> photos = const <SitePhoto>[],
  String memo = '처음 메모',
}) {
  return state.addSiteLog(
    projectId: projectId,
    date: DateTime(2026, 12, 4),
    workerCount: workerCount,
    workerNames: const <String>['김민수'],
    materials: const <MaterialUsage>[
      MaterialUsage(name: '시멘트', quantity: 10, unit: '포'),
    ],
    photos: photos,
    memo: memo,
  );
}

void main() {
  group('일지 수정', () {
    test('같은 일지가 새 내용으로 바뀌고 목록 건수·작성 정보는 그대로다', () async {
      final AppState state = await _signedInState();
      final Project project = state.addProject(
        name: '하남 A-2 물류센터 신축',
        address: '경기 하남',
        client: '한빛물류',
      );
      final SiteLog log = _addLog(state, project.id);

      final SiteLog updated = await state.updateSiteLogWithPhotoUpload(
        existing: log,
        date: DateTime(2026, 12, 3),
        workerCount: 5,
        workerNames: const <String>['김민수', '박지훈'],
        materials: const <MaterialUsage>[
          MaterialUsage(name: '철근', quantity: 4, unit: '톤'),
        ],
        photos: const <SitePhoto>[],
        memo: '오후 타설로 변경',
      );

      expect(state.logs, hasLength(1), reason: '수정은 새 일지를 만들지 않습니다');
      expect(updated.id, log.id);
      expect(updated.author, log.author, reason: '작성자는 처음 쓴 사람 그대로');
      expect(updated.createdAt, log.createdAt, reason: '작성 시각 그대로');

      final SiteLog stored = state.logs.single;
      expect(stored.memo, '오후 타설로 변경');
      expect(stored.workerCount, 5);
      expect(stored.workerNames, <String>['김민수', '박지훈']);
      expect(stored.date, DateTime(2026, 12, 3));
      expect(stored.materials.single.name, '철근');
      expect(state.logCountForProject(project.id), 1);
    });

    test('일지에서 뺀 사진은 그 일지의 사진 목록에서 사라진다', () async {
      final AppState state = await _signedInState();
      final Project project = state.addProject(
        name: '하남 A-2 물류센터 신축',
        address: '경기 하남',
        client: '한빛물류',
      );
      const SitePhoto first = SitePhoto(
        id: 'photo-a',
        caption: '기초 철근 배근',
        paletteIndex: 0,
      );
      const SitePhoto second = SitePhoto(
        id: 'photo-b',
        caption: '콘크리트 타설',
        paletteIndex: 1,
      );
      final SiteLog log = _addLog(
        state,
        project.id,
        photos: const <SitePhoto>[first, second],
      );
      expect(state.logs.single.photos, hasLength(2));

      await state.updateSiteLogWithPhotoUpload(
        existing: log,
        date: log.date,
        workerCount: log.workerCount,
        workerNames: log.workerNames,
        materials: log.materials,
        photos: const <SitePhoto>[second],
        memo: log.memo,
      );

      expect(
        state.logs.single.photos.map((SitePhoto p) => p.id),
        <String>['photo-b'],
        reason: '남긴 사진만 일지에 남습니다',
      );
    });
  });

  group('일지 삭제', () {
    test('삭제한 일지는 목록 · 현장 일지 건수 · 합계에서 빠진다', () async {
      final AppState state = await _signedInState();
      final Project project = state.addProject(
        name: '하남 A-2 물류센터 신축',
        address: '경기 하남',
        client: '한빛물류',
      );
      final SiteLog keep = _addLog(state, project.id, workerCount: 2, memo: '남길 일지');
      final SiteLog remove = _addLog(state, project.id, workerCount: 6, memo: '지울 일지');

      expect(state.logCountForProject(project.id), 2);
      // 같은 날짜 일지는 그날의 인원을 가장 큰 값으로 세므로 2명·6명 → 6명입니다.
      expect(state.totalWorkersForProject(project.id), 6);

      await state.deleteSiteLog(remove.id);

      expect(state.logs.map((SiteLog l) => l.id), <String>[keep.id]);
      expect(state.logCountForProject(project.id), 1);
      expect(state.totalWorkersForProject(project.id), 2);
    });

    test('없는 일지 id 는 아무 것도 지우지 않는다', () async {
      final AppState state = await _signedInState();
      final Project project = state.addProject(
        name: '하남 A-2 물류센터 신축',
        address: '경기 하남',
        client: '한빛물류',
      );
      _addLog(state, project.id);

      await state.deleteSiteLog('log-없는-id');

      expect(state.logs, hasLength(1));
    });
  });

  group('일지 화면 — 수정 · 삭제', () {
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
    }

    /// 화면 아래쪽 '이 현장의 최근 일지' 목록까지 내립니다.
    Future<void> scrollToRecentLogs(WidgetTester tester) async {
      await tester.drag(find.byType(ListView), const Offset(0, -2400));
      await tester.pumpAndSettle();
    }

    testWidgets('최근 일지의 수정을 누르면 기존 내용이 채워지고, 저장하면 목록에 반영된다',
        (WidgetTester tester) async {
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(400, 1000);
      addTearDown(tester.view.reset);

      await openLogEntry(tester);
      await scrollToRecentLogs(tester);

      // 데모 일지 log-1 (오늘 · 이수진) 의 수정 버튼
      final Finder editButton = find.byKey(const Key('site-log-edit-log-1'));
      expect(editButton, findsOneWidget);

      await tester.tap(editButton);
      await tester.pumpAndSettle();

      // 수정 화면 — 제목이 '현장 일지 수정' 이고 기존 메모가 채워져 있습니다.
      expect(find.text('현장 일지 수정'), findsOneWidget);

      // 메모 칸은 화면 아래쪽이라 내려서 확인합니다.
      await tester.drag(find.byType(ListView), const Offset(0, -2400));
      await tester.pumpAndSettle();
      final TextField memoField =
          tester.widget<TextField>(find.byKey(const Key('site-log-memo')));
      expect(
        memoField.controller!.text,
        '오전에 2층 슬래브 철근 배근 완료. 오후 타설은 레미콘 3대 도착 후 진행 예정.',
        reason: '수정 화면에 기존 일지의 작업 내용이 채워져야 합니다',
      );
      expect(find.text('수정 저장'), findsOneWidget);

      // 메모를 고치고 저장
      await tester.enterText(
        find.byKey(const Key('site-log-memo')),
        '오후 타설 완료로 정정',
      );
      await tester.pumpAndSettle();

      final Finder save = find.byKey(const Key('site-log-save'));
      await tester.ensureVisible(save);
      await tester.pumpAndSettle();
      await tester.tap(save);
      await tester.pumpAndSettle();

      // 작성 화면으로 돌아오고, 최근 일지에 고친 메모가 보입니다.
      await scrollToRecentLogs(tester);
      expect(find.text('오후 타설 완료로 정정'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('삭제는 확인 대화상자에서 취소하면 지워지지 않는다',
        (WidgetTester tester) async {
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(400, 1000);
      addTearDown(tester.view.reset);

      await openLogEntry(tester);
      await scrollToRecentLogs(tester);

      await tester.tap(find.byKey(const Key('site-log-delete-log-1')));
      await tester.pumpAndSettle();

      expect(find.text('이 일지를 삭제할까요?'), findsOneWidget);
      await tester.tap(find.byKey(const Key('site-log-delete-cancel')));
      await tester.pumpAndSettle();

      expect(find.text('이 일지를 삭제할까요?'), findsNothing);
      expect(find.byKey(const Key('site-log-delete-log-1')), findsOneWidget,
          reason: '취소하면 일지가 그대로 남습니다');
    });

    testWidgets('삭제를 확인하면 최근 일지에서 사라지고 현장 카드의 일지 건수가 줄어든다',
        (WidgetTester tester) async {
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(400, 1000);
      addTearDown(tester.view.reset);

      await openLogEntry(tester);
      await scrollToRecentLogs(tester);

      await tester.tap(find.byKey(const Key('site-log-delete-log-1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('site-log-delete-confirm')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('site-log-delete-log-1')), findsNothing,
          reason: '삭제한 일지는 최근 일지 목록에서 빠집니다');
      expect(
        find.text('오전에 2층 슬래브 철근 배근 완료. 오후 타설은 레미콘 3대 도착 후 진행 예정.'),
        findsNothing,
      );

      // 현장 목록으로 돌아가면 이 현장의 일지 건수가 2건 → 1건으로 줄어 있습니다.
      await tester.tap(find.byTooltip('현장 목록으로'));
      await tester.pumpAndSettle();
      expect(find.text('일지 2건'), findsOneWidget);
      expect(find.text('일지 1건'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('관리자 대시보드 일지 상세에서도 수정 화면으로 가고, 삭제도 확인 후 된다',
        (WidgetTester tester) async {
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(430, 3000);
      addTearDown(tester.view.reset);

      await tester.pumpWidget(const SmartSiteApp());
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('demo-owner')));
      await tester.pumpAndSettle();

      final DateTime now = DateTime.now();
      final Finder dayRow = find.byKey(
        Key('dashboard-project-day-p1-${now.year}-${now.month}-${now.day}'),
      );

      // 오늘 하남 현장 일지는 한 건이라 날짜 줄을 누르면 바로 상세가 열립니다.
      await tester.tap(dayRow);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('log-detail-edit')), findsOneWidget);
      expect(find.byKey(const Key('log-detail-delete')), findsOneWidget);

      await tester.tap(find.byKey(const Key('log-detail-edit')));
      await tester.pumpAndSettle();
      expect(find.text('현장 일지 수정'), findsOneWidget);

      await tester.tap(find.byTooltip('현장 목록으로'));
      await tester.pumpAndSettle();

      // 다시 상세를 열어 삭제 — 확인 대화상자를 거쳐 상세가 닫힙니다.
      await tester.tap(dayRow);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('log-detail-delete')));
      await tester.pumpAndSettle();
      expect(find.text('이 일지를 삭제할까요?'), findsOneWidget);

      await tester.tap(find.byKey(const Key('site-log-delete-confirm')));
      await tester.pumpAndSettle();

      expect(find.text('일지를 삭제했습니다.'), findsOneWidget);
      expect(find.text('투입 인원'), findsNothing, reason: '상세 시트가 닫힙니다');
      expect(tester.takeException(), isNull);
    });
  });
}
