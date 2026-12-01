// 현장 일지 사진 첨부 · 미리보기 · 저장 테스트 (Firebase 없이 인메모리 데모 모드)
//
// · 사진 선택기(PhotoPickerService.override)에 가짜 이미지를 넣어
//   실제 파일 선택 창 없이 첨부 UI 를 그대로 검사합니다.
// · 고른 사진은 첨부 직후 JPEG 로 압축되고(photo_codec_test.dart 에서 따로 검증),
//   데모 모드에서는 Firebase 에 쓰지 않고 메모리 바이트로 미리보기합니다.
import 'dart:convert';
import 'dart:typed_data';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';

import 'package:smart_site_app/cloud_backend.dart';
import 'package:smart_site_app/main.dart';
import 'package:smart_site_app/photo_codec.dart';

/// 1x1 투명 PNG — 실제로 디코딩되는 가장 작은 이미지
final Uint8List kTinyPng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
);

XFile _fakeFile(String name) =>
    XFile.fromData(kTinyPng, name: name, mimeType: 'image/jpeg');

Future<void> _openLogEntry(WidgetTester tester) async {
  await tester.pumpWidget(const SmartSiteApp());
  await tester.pumpAndSettle();

  await tester.tap(find.byKey(const Key('demo-employee')));
  await tester.pumpAndSettle();

  await tester.tap(find.text('현장 일지'));
  await tester.pumpAndSettle();

  await tester.tap(find.text('하남 A-2 물류센터 신축').first);
  await tester.pumpAndSettle();
}

Future<void> _tapAddPhoto(WidgetTester tester) async {
  final Finder button = find.byKey(const Key('site-log-add-photo'));
  await tester.ensureVisible(button);
  await tester.pumpAndSettle();
  await tester.tap(button);
  await tester.pumpAndSettle();
}

void main() {
  tearDown(() => PhotoPickerService.override = null);

  testWidgets('사진 두 장을 첨부하면 미리보기·개별 삭제가 되고, 저장하면 첨부가 초기화된다',
      (WidgetTester tester) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(400, 1000);
    addTearDown(tester.view.reset);

    PhotoPickerService.override =
        () async => <XFile>[_fakeFile('장비_점검.jpg'), _fakeFile('타설_전.jpg')];

    await _openLogEntry(tester);
    expect(find.text('현장 사진'), findsOneWidget);

    // ── 사진 2장 첨부 ────────────────────────────────────────────────────
    await _tapAddPhoto(tester);
    expect(find.text('2장 첨부됨'), findsOneWidget);
    expect(find.byType(PhotoThumb), findsNWidgets(2));
    // 실제 사진(JPEG 로 압축된 메모리 바이트)으로 그려졌는지
    expect(find.byType(Image), findsNWidgets(2));
    expect(tester.takeException(), isNull);

    // 첨부된 사진은 JPEG 로 다시 인코딩되어 있습니다.
    final PhotoThumb firstThumb =
        tester.widget<PhotoThumb>(find.byType(PhotoThumb).first);
    expect(looksLikeJpeg(firstThumb.photo.bytes!), isTrue);
    expect(firstThumb.photo.bytes!.length, lessThanOrEqualTo(kPhotoMaxBytes));

    // ── 개별 삭제 (X) ────────────────────────────────────────────────────
    final Finder firstDelete = find.descendant(
      of: find.byType(PhotoThumb).first,
      matching: find.byIcon(Icons.close_rounded),
    );
    await tester.tap(firstDelete);
    await tester.pumpAndSettle();
    expect(find.text('1장 첨부됨'), findsOneWidget);
    expect(find.byType(PhotoThumb), findsOneWidget);

    // ── 저장 → 첨부 초기화 ───────────────────────────────────────────────
    final Finder save = find.byKey(const Key('site-log-save'));
    await tester.ensureVisible(save);
    await tester.pumpAndSettle();
    await tester.tap(save);
    await tester.pumpAndSettle();

    expect(find.textContaining('일지가 저장되었습니다'), findsOneWidget);
    expect(find.text('사진을 첨부하면 관리자도 바로 볼 수 있어요'), findsOneWidget);
    expect(find.byType(PhotoThumb), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('저장한 일지 사진이 관리자 대시보드 사진 섹션에 보이고, 탭하면 크게 볼 수 있다',
      (WidgetTester tester) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(400, 2000);
    addTearDown(tester.view.reset);

    PhotoPickerService.override = () async => <XFile>[_fakeFile('기초_철근.jpg')];

    await _openLogEntry(tester);
    await _tapAddPhoto(tester);
    expect(find.text('1장 첨부됨'), findsOneWidget);

    final Finder save = find.byKey(const Key('site-log-save'));
    await tester.ensureVisible(save);
    await tester.pumpAndSettle();
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.textContaining('일지가 저장되었습니다'), findsOneWidget);
    await tester.tap(find.byTooltip('현장 목록으로'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('내 계정 · 업체 정보'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('로그아웃 / 다른 계정으로 전환'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('demo-owner')));
    await tester.pumpAndSettle();

    // 대시보드의 '현장 사진' 섹션은 요약·일별 인원·자재 아래에 있어서 스크롤해 내려갑니다.
    final Finder dashboardList = find.byType(ListView).first;
    for (int i = 0; i < 12 && find.text('현장 사진').evaluate().isEmpty; i++) {
      await tester.drag(dashboardList, const Offset(0, -400));
      await tester.pumpAndSettle();
    }
    expect(find.text('현장 사진'), findsOneWidget);

    // 사진 섹션에 방금 올린 사진(메모리 바이트)이 실제 이미지로 보입니다.
    final Finder uploadedThumb = find.byWidgetPredicate(
      (Widget widget) => widget is PhotoThumb && widget.photo.bytes != null,
    );
    expect(uploadedThumb, findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (Widget widget) =>
            widget is Image && widget.image is MemoryImage,
      ),
      findsWidgets,
    );

    // ── 탭하면 크게 보기 다이얼로그 ───────────────────────────────────────
    await tester.ensureVisible(uploadedThumb);
    await tester.pumpAndSettle();
    await tester.tap(uploadedThumb);
    await tester.pumpAndSettle();

    expect(find.byType(InteractiveViewer), findsOneWidget);
    // XFile.fromData 는 플랫폼에 따라 파일명이 비어 올 수 있어 기본 설명으로 확인합니다.
    expect(find.text('현장 사진 1'), findsWidgets);
    expect(find.textContaining('두 손가락으로 벌리면'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('Firestore photos 배열과 photoUrls 를 합쳐 사진 목록을 만든다', () {
    final List<SitePhoto> withoutUrls = sitePhotosFromCloud(
      <dynamic>[
        <String, dynamic>{'id': 'photo-1', 'caption': '기초 철근', 'paletteIndex': 0},
        <String, dynamic>{'id': 'photo-2', 'caption': '타설', 'paletteIndex': 1},
      ],
      const <String>[],
    );
    expect(withoutUrls.length, 2);
    expect(withoutUrls.first.url, isNull);

    final List<SitePhoto> withUrls = sitePhotosFromCloud(
      <dynamic>[
        <String, dynamic>{
          'id': 'photo-1',
          'caption': '기초 철근',
          'paletteIndex': 0,
          'url': 'https://example.com/0.jpg',
        },
        <String, dynamic>{'id': 'photo-2', 'caption': '타설', 'paletteIndex': 1},
      ],
      const <String>[
        'https://example.com/0.jpg',
        'https://example.com/1.jpg',
      ],
    );
    expect(withUrls[0].url, 'https://example.com/0.jpg');
    expect(withUrls[1].url, 'https://example.com/1.jpg');

    // photos 배열이 비어 있고 photoUrls 만 있는 문서도 보입니다.
    final List<SitePhoto> urlOnly = sitePhotosFromCloud(
      const <dynamic>[],
      const <String>['https://example.com/a.jpg'],
    );
    expect(urlOnly.single.url, 'https://example.com/a.jpg');
    expect(urlOnly.single.caption, '현장 사진 1');
  });

  test('사진 저장 오류는 한국어 안내로 바뀐다', () {
    final String denied = friendlyPhotoError(
      FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied'),
    );
    expect(denied, contains('권한'));

    final String tooBig = friendlyPhotoError(
      FirebaseException(
        plugin: 'cloud_firestore',
        code: 'invalid-argument',
        message: 'Document exceeds the maximum allowed size',
      ),
    );
    expect(tooBig, contains('1MB'));

    final String offline = friendlyPhotoError(
      FirebaseException(plugin: 'cloud_firestore', code: 'unavailable'),
    );
    expect(offline, contains('네트워크'));

    final String quota = friendlyPhotoError(
      FirebaseException(plugin: 'cloud_firestore', code: 'resource-exhausted'),
    );
    expect(quota, contains('무료 사용량'));

    // 이미 한국어인 CloudException 문구는 그대로 보여 줍니다.
    expect(
      friendlyPhotoError(
        const CloudException('photo-too-large', '사진 한 장이 너무 큽니다.'),
      ),
      '사진 한 장이 너무 큽니다.',
    );
  });
}
