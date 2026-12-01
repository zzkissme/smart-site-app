// 사진 압축 · Firestore 직렬화 단위 테스트 (Firebase 연결 없이 동작)
//
// · image_picker 로 고른 사진을 항상 JPEG · 약 250KB 이하로 줄이는지 확인합니다.
// · 일지 문서에는 사진 본문(base64)이 들어가지 않고 메타데이터만 들어가는지,
//   사진 문서는 { base64, label, order, createdAt } 로 오가는지 확인합니다.
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import 'package:smart_site_app/cloud_backend.dart';
import 'package:smart_site_app/main.dart';
import 'package:smart_site_app/photo_codec.dart';

/// 1x1 투명 PNG — 실제로 디코딩되는 가장 작은 이미지
final Uint8List kTinyPng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
);

/// 사진처럼 색이 고르지 않은(압축하기 가장 어려운) 큰 이미지
Uint8List noisyPng(int width, int height, {int seed = 1}) {
  final Random random = Random(seed);
  final img.Image image = img.Image(width: width, height: height);
  for (final img.Pixel pixel in image) {
    pixel
      ..r = random.nextInt(256)
      ..g = random.nextInt(256)
      ..b = random.nextInt(256);
  }
  return img.encodePng(image);
}

void main() {
  group('사진 압축', () {
    test('큰 사진은 JPEG · 약 250KB 이하로 줄어든다', () {
      final Uint8List source = noisyPng(1600, 1200);
      expect(source.length, greaterThan(1024 * 1024)); // 원본은 1MB 훨씬 위

      final PhotoCompressionResult result = compressPhoto(source);

      expect(looksLikeJpeg(result.bytes), isTrue);
      expect(result.sizeInBytes, lessThanOrEqualTo(kPhotoMaxBytes));
      expect(result.width, lessThanOrEqualTo(kPhotoMaxEdge));
      expect(result.height, lessThanOrEqualTo(kPhotoMaxEdge));
      // 아주 복잡한(노이즈) 사진은 한도를 맞추려고 해상도를 더 줄일 수 있습니다.
      expect(max(result.width, result.height), greaterThanOrEqualTo(600));

      // 다시 디코딩해서 유효한 JPEG 인지 확인
      final img.Image? decoded = img.decodeImage(result.bytes);
      expect(decoded, isNotNull);
      expect(decoded!.width, result.width);
      expect(decoded.height, result.height);
    });

    test('보통 사진은 1024px 을 유지하면서 250KB 이하로 줄어든다', () {
      // 실제 현장 사진처럼 색이 부드럽게 변하는 이미지
      final img.Image image = img.Image(width: 2000, height: 1500);
      for (final img.Pixel pixel in image) {
        final int x = pixel.x;
        final int y = pixel.y;
        pixel
          ..r = (x * 255 ~/ 2000)
          ..g = (y * 255 ~/ 1500)
          ..b = ((x + y) * 255 ~/ 3500);
      }
      final Uint8List source = img.encodePng(image);

      final PhotoCompressionResult result = compressPhoto(source);
      expect(looksLikeJpeg(result.bytes), isTrue);
      expect(result.width, kPhotoMaxEdge);
      expect(result.height, 768);
      expect(result.sizeInBytes, lessThanOrEqualTo(kPhotoMaxBytes));
    });

    test('작은 PNG 도 JPEG 로 바뀐다', () {
      final Uint8List jpeg = compressPhotoToJpeg(kTinyPng);
      expect(looksLikeJpeg(jpeg), isTrue);
      expect(jpeg.length, lessThanOrEqualTo(kPhotoMaxBytes));
    });

    test('세로로 긴 사진도 긴 변 1024 를 넘지 않는다', () {
      final Uint8List source = noisyPng(600, 1500, seed: 3);
      final PhotoCompressionResult result = compressPhoto(source);
      expect(max(result.width, result.height), kPhotoMaxEdge);
      expect(result.height, greaterThan(result.width));
    });

    test('사진이 아닌 데이터는 한국어 안내와 함께 실패한다', () {
      expect(
        () => compressPhotoToJpeg(Uint8List.fromList(<int>[1, 2, 3, 4, 5])),
        throwsA(isA<PhotoCompressionException>().having(
          (PhotoCompressionException e) => e.message,
          'message',
          contains('지원하지 않는 사진 형식'),
        )),
      );
    });

    test('빈 데이터는 실패한다', () {
      expect(
        () => compressPhotoToJpeg(Uint8List(0)),
        throwsA(isA<PhotoCompressionException>()),
      );
    });
  });

  group('base64 직렬화', () {
    test('사진 바이트 → base64 → 바이트 왕복', () {
      final Uint8List jpeg = compressPhotoToJpeg(noisyPng(400, 300));
      final String encoded = encodePhotoBase64(jpeg);
      expect(encoded.isNotEmpty, isTrue);
      expect(decodePhotoBase64(encoded), jpeg);
    });

    test('깨진 base64 는 null 로 돌려준다', () {
      expect(decodePhotoBase64('not-base64!!'), isNull);
      expect(decodePhotoBase64(null), isNull);
      expect(decodePhotoBase64(''), isNull);
    });

    test('사진 문서 필드는 base64 · label · order · createdAt 이다', () {
      final Uint8List jpeg = compressPhotoToJpeg(kTinyPng);
      final DateTime now = DateTime(2026, 12, 1, 17, 30);
      final CloudPhotoUpload upload = CloudPhotoUpload(
        id: 'photo-1',
        label: '기초 철근 배근',
        order: 0,
        bytes: jpeg,
        createdAt: now,
      );

      final Map<String, dynamic> fields = upload.toMap();
      expect(fields.keys.toSet(),
          <String>{'base64', 'label', 'order', 'createdAt'});
      expect(fields['label'], '기초 철근 배근');
      expect(fields['order'], 0);
      expect(fields['createdAt'], isA<Timestamp>());
      expect(decodePhotoBase64(fields['base64']), jpeg);

      // 문서 → 화면용 사진 (label 이 캡션으로, base64 가 bytes 로 복원)
      final CloudLogPhoto? restored = CloudLogPhoto.fromMap('photo-1', fields);
      expect(restored, isNotNull);
      expect(restored!.label, '기초 철근 배근');
      expect(restored.order, 0);
      expect(restored.bytes, jpeg);

      final SitePhoto photo = SitePhoto.fromCloudPhoto(restored);
      expect(photo.id, 'photo-1');
      expect(photo.caption, '기초 철근 배근');
      expect(photo.bytes, jpeg);
      expect(photo.hasImage, isTrue);
    });

    test('base64 가 없는 사진 문서는 읽지 않는다', () {
      expect(CloudLogPhoto.fromMap('x', <String, dynamic>{'label': 'a'}), isNull);
    });
  });

  group('일지 문서 메타데이터', () {
    test('일지 문서에는 사진 본문 없이 photoCount · photoLabels 만 들어간다', () {
      final Uint8List jpeg = compressPhotoToJpeg(kTinyPng);
      final SiteLog log = SiteLog(
        id: 'log-1',
        projectId: 'p-1',
        date: DateTime(2026, 12, 1),
        author: '김민수',
        workerCount: 2,
        workerNames: const <String>['김민수', '박지훈'],
        materials: const <MaterialUsage>[
          MaterialUsage(name: '시멘트', quantity: 40, unit: '포'),
        ],
        photos: <SitePhoto>[
          SitePhoto(
            id: 'photo-1',
            caption: '기초 철근',
            paletteIndex: 0,
            bytes: jpeg,
          ),
          const SitePhoto(id: 'photo-2', caption: '타설 전', paletteIndex: 1),
        ],
        memo: '오후 타설 예정',
        createdAt: DateTime(2026, 12, 1, 17, 30),
      );

      final Map<String, dynamic> data = siteLogDocumentData(log);
      expect(data['photoCount'], 2);
      expect(data['photoLabels'], <String>['기초 철근', '타설 전']);
      expect(data['author'], '김민수');
      expect(data['memo'], '오후 타설 예정');

      // 사진 본문(base64)은 절대 일지 문서에 들어가지 않습니다.
      final String serialized = data.toString();
      expect(serialized.contains('base64'), isFalse);

      final List<dynamic> photos = data['photos'] as List<dynamic>;
      expect(photos.length, 2);
      expect(photos.first['id'], 'photo-1');
      expect(photos.first['caption'], '기초 철근');
      expect(photos.first['hasPhoto'], isTrue);
      expect(photos[1].containsKey('hasPhoto'), isFalse);
    });

    test('메타데이터 문서가 작은지(1MB 한도 여유) 확인', () {
      final Uint8List jpeg = compressPhotoToJpeg(noisyPng(1200, 900));
      final SiteLog log = SiteLog(
        id: 'log-2',
        projectId: 'p-1',
        date: DateTime(2026, 12, 1),
        author: '김민수',
        workerCount: 1,
        workerNames: const <String>['김민수'],
        materials: const <MaterialUsage>[],
        photos: <SitePhoto>[
          for (int i = 0; i < 5; i++)
            SitePhoto(
              id: 'photo-$i',
              caption: '현장 사진 ${i + 1}',
              paletteIndex: i,
              bytes: jpeg,
            ),
        ],
        memo: '사진 5장',
        createdAt: DateTime(2026, 12, 1),
      );

      // 사진 5장이어도 일지 문서는 몇 KB 수준입니다.
      expect(siteLogDocumentData(log).toString().length, lessThan(4096));
      // 사진 문서 한 개(base64)도 1MB 안에 넉넉히 들어갑니다.
      expect((jpeg.length * 4 / 3).ceil(), lessThan(1024 * 1024));
    });
  });

  group('사진 설명(캡션)', () {
    test('파일 이름에서 확장자를 떼고, 웹의 scaled_ 접두어도 벗긴다', () {
      expect(photoCaptionFromFileName('기초_철근.jpg', 1), '기초_철근');
      expect(photoCaptionFromFileName('scaled_test-photo-20261201.jpg', 1),
          'test-photo-20261201');
      expect(photoCaptionFromFileName('C:\\photos\\현장.png', 2), '현장');
      expect(photoCaptionFromFileName('', 3), '현장 사진 3');
      expect(photoCaptionFromFileName('scaled_.jpg', 4), '현장 사진 4');
      // 너무 긴 이름은 24자로 줄입니다.
      expect(
        photoCaptionFromFileName('0123456789012345678901234567890.jpg', 1).length,
        24,
      );
    });
  });

  group('사진 합치기', () {
    test('서브컬렉션에서 읽은 실제 사진을 메타데이터에 합친다', () {
      final Uint8List jpeg = compressPhotoToJpeg(kTinyPng);
      final List<SitePhoto> metadata = <SitePhoto>[
        const SitePhoto(id: 'photo-1', caption: '기초 철근', paletteIndex: 0),
        const SitePhoto(id: 'photo-2', caption: '타설 전', paletteIndex: 1),
      ];
      final List<SitePhoto> stored = <SitePhoto>[
        SitePhoto(id: 'photo-1', caption: '', paletteIndex: 0, bytes: jpeg),
      ];

      final List<SitePhoto> merged = mergeStoredPhotos(metadata, stored);
      expect(merged.length, 2);
      expect(merged.first.bytes, jpeg);
      expect(merged.first.caption, '기초 철근'); // 메타데이터 캡션 유지
      expect(merged[1].bytes, isNull);

      // 저장된 사진이 비어 있으면 메타데이터 그대로
      expect(mergeStoredPhotos(metadata, <SitePhoto>[]), metadata);
    });

    test('메타데이터에 없는 사진도 저장 순서대로 덧붙인다', () {
      final Uint8List jpeg = compressPhotoToJpeg(kTinyPng);
      final List<SitePhoto> merged = mergeStoredPhotos(
        const <SitePhoto>[],
        <SitePhoto>[
          SitePhoto(id: 'photo-a', caption: '현장 사진 1', paletteIndex: 0, bytes: jpeg),
          SitePhoto(id: 'photo-b', caption: '현장 사진 2', paletteIndex: 1, bytes: jpeg),
        ],
      );
      expect(merged.map((SitePhoto p) => p.id), <String>['photo-a', 'photo-b']);
    });
  });
}
