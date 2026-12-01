// =============================================================================
//  현장 사진 압축 · 직렬화 (순수 Dart — Firebase 없이 테스트 가능)
// =============================================================================
//
//  무료 Firebase(Spark) 요금제에서는 Cloud Storage 를 쓸 수 없어서, 사진을
//  Firestore 문서(base64 문자열)로 저장합니다. Firestore 문서 하나는 1MB 를
//  넘을 수 없으므로 사진 한 장을 항상 **JPEG · 약 250KB 이하**로 줄여 둡니다.
//  (base64 로 바꾸면 약 1.33배가 되어도 340KB 안팎 — 1MB 한도에 여유가 큽니다)
//
//  · image_picker 로 고를 때도 maxWidth/maxHeight 1024 · quality 70 으로 한 번
//    줄이지만, 웹 브라우저(image_picker_for_web)는 그 옵션을 무시하므로
//    [compressPhotoToJpeg] 가 어떤 형식(PNG · WebP · HEIC 디코딩 가능 시 등)의
//    사진이든 다시 디코딩 → 리사이즈 → JPEG 재인코딩을 보장합니다.
// =============================================================================

import 'dart:convert';
import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// 사진 한 장의 상한 (JPEG 바이트). Firestore 1MB 문서 한도에 여유를 둡니다.
const int kPhotoMaxBytes = 250 * 1024;

/// 사진의 긴 변 상한 (px). 휴대폰으로 찍은 고화질 사진도 이 크기로 줄입니다.
const int kPhotoMaxEdge = 1024;

/// 사진을 압축하지 못했을 때 — [message] 는 화면에 그대로 보여 줄 한국어 문구.
class PhotoCompressionException implements Exception {
  const PhotoCompressionException(this.message);

  final String message;

  @override
  String toString() => 'PhotoCompressionException: $message';
}

/// 압축 결과 — 저장되는 JPEG 바이트와 그 크기 정보.
class PhotoCompressionResult {
  const PhotoCompressionResult({
    required this.bytes,
    required this.width,
    required this.height,
    required this.quality,
    required this.originalBytes,
  });

  final Uint8List bytes;
  final int width;
  final int height;
  final int quality;
  final int originalBytes;

  int get sizeInBytes => bytes.length;

  /// "240KB · 1024×768" 형태의 안내 문구
  String get summary => '${(sizeInBytes / 1024).round()}KB · ${width}×$height';
}

/// 어떤 이미지든 JPEG 로 바꿔 [maxBytes] 이하로 줄입니다.
///
/// 1. 디코딩 (실패하면 [PhotoCompressionException])
/// 2. EXIF 회전 정보 반영(bakeOrientation) — 세로로 찍은 사진이 눕지 않게
/// 3. 긴 변이 [maxEdge] 를 넘으면 비율을 유지하며 축소
/// 4. 품질을 82 → 32 까지 낮춰 가며 JPEG 인코딩
/// 5. 그래도 크면 해상도를 줄여 다시 인코딩 (최소 160px 까지)
Uint8List compressPhotoToJpeg(
  Uint8List source, {
  int maxBytes = kPhotoMaxBytes,
  int maxEdge = kPhotoMaxEdge,
  int startQuality = 82,
}) =>
    compressPhoto(
      source,
      maxBytes: maxBytes,
      maxEdge: maxEdge,
      startQuality: startQuality,
    ).bytes;

/// [compressPhotoToJpeg] 의 자세한 결과(크기 · 품질)까지 돌려줍니다.
PhotoCompressionResult compressPhoto(
  Uint8List source, {
  int maxBytes = kPhotoMaxBytes,
  int maxEdge = kPhotoMaxEdge,
  int startQuality = 82,
}) {
  if (source.isEmpty) {
    throw const PhotoCompressionException('사진 내용이 비어 있습니다.');
  }

  img.Image? decoded;
  try {
    decoded = img.decodeImage(source);
  } catch (_) {
    decoded = null;
  }
  if (decoded == null) {
    throw const PhotoCompressionException(
      '지원하지 않는 사진 형식입니다. JPG · PNG 사진을 골라 주세요.',
    );
  }

  img.Image working = decoded;
  try {
    working = img.bakeOrientation(working);
  } catch (_) {
    // 회전 정보를 읽지 못하면 원본 그대로 진행합니다.
  }

  // 3채널(알파 제거)로 맞춰 JPEG 인코딩을 가볍게 합니다.
  if (working.numChannels != 3) {
    working = working.convert(numChannels: 3);
  }

  working = _fitWithin(working, maxEdge);

  const List<int> qualities = <int>[82, 72, 62, 52, 42, 32];
  final List<int> ladder = <int>[
    for (final int q in qualities)
      if (q <= startQuality) q,
  ];

  int quality = ladder.isEmpty ? startQuality : ladder.first;
  Uint8List? encoded;
  int attempted = 0;
  int usedQuality = quality;

  while (attempted < 10) {
    attempted++;
    usedQuality = quality;
    encoded = img.encodeJpg(working, quality: usedQuality);
    if (encoded.length <= maxBytes) break;

    final int nextQuality = _nextQuality(usedQuality);
    if (nextQuality < usedQuality && nextQuality >= 30) {
      quality = nextQuality;
      continue;
    }

    // 품질을 더 낮출 수 없으면 해상도를 줄입니다.
    if (working.width <= 160 && working.height <= 160) break;
    final double ratio =
        (maxBytes / encoded.length).clamp(0.35, 1.0).toDouble();
    final double scale = ratio >= 0.95 ? 0.85 : (ratio < 0.5 ? 0.6 : 0.8);
    final int width = (working.width * scale).round().clamp(1, working.width);
    final int height = (working.height * scale).round().clamp(1, working.height);
    if (width == working.width && height == working.height) break;
    working = img.copyResize(
      working,
      width: width,
      height: height,
      interpolation: img.Interpolation.linear,
    );
    quality = 72;
  }

  if (encoded == null) {
    throw const PhotoCompressionException('사진을 JPEG 로 바꾸지 못했습니다.');
  }
  if (encoded.length > maxBytes) {
    // 아주 드문 경우(복잡한 노이즈 사진 등) — 마지막 결과라도 돌려줍니다.
    // Firestore 문서 한도(1MB)에는 여전히 여유가 있습니다.
    return PhotoCompressionResult(
      bytes: encoded,
      width: working.width,
      height: working.height,
      quality: usedQuality,
      originalBytes: source.length,
    );
  }

  return PhotoCompressionResult(
    bytes: encoded,
    width: working.width,
    height: working.height,
    quality: usedQuality,
    originalBytes: source.length,
  );
}

/// 긴 변이 [maxEdge] 를 넘지 않도록 비율을 유지하며 줄입니다.
img.Image _fitWithin(img.Image image, int maxEdge) {
  final int longest =
      image.width > image.height ? image.width : image.height;
  if (longest <= maxEdge) return image;
  final double scale = maxEdge / longest;
  final int width = (image.width * scale).round().clamp(1, image.width);
  final int height = (image.height * scale).round().clamp(1, image.height);
  return img.copyResize(
    image,
    width: width,
    height: height,
    interpolation: img.Interpolation.linear,
  );
}

/// 품질 사다리에서 한 단계 낮은 값 (없으면 8씩 낮춤)
int _nextQuality(int quality) {
  const List<int> steps = <int>[82, 72, 62, 52, 42, 32];
  for (final int step in steps) {
    if (step < quality) return step;
  }
  return quality - 8;
}

/// 사진 바이트를 Firestore 필드에 넣을 base64 문자열로 바꿉니다.
String encodePhotoBase64(Uint8List bytes) => base64Encode(bytes);

/// Firestore 에 저장된 base64 문자열을 사진 바이트로 되돌립니다.
/// 값이 비었거나 깨져 있으면 null.
Uint8List? decodePhotoBase64(Object? value) {
  if (value is! String || value.isEmpty) return null;
  try {
    return base64Decode(value);
  } catch (_) {
    return null;
  }
}

/// JPEG 파일인지 (SOI 0xFFD8) — 저장·압축 결과 확인용
bool looksLikeJpeg(Uint8List bytes) =>
    bytes.length > 3 && bytes[0] == 0xFF && bytes[1] == 0xD8;
