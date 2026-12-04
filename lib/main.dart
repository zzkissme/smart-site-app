// =============================================================================
//  오늘도 출근 (Smart Site) — 현장 · 인력 관리 앱 UI
// =============================================================================
//
//  ▶ 실행 방법
//    1) 터미널에서  flutter create smart_site_app
//    2) 이 파일을  smart_site_app/lib/main.dart  에 덮어쓰기
//    3) cd smart_site_app && flutter run   (아이폰 / 안드로이드 / 웹 / 데스크톱)
//
//  ▶ 이 파일의 구성 (아래 섹션 주석 순서대로 읽으면 됩니다)
//    [1] 앱 진입점 · 테마 · 공통 색상
//    [2] 모델 (Project, AttendanceRecord, SiteLog, SitePhoto, MaterialUsage)
//    [3] 인메모리 상태 (AppState) + 상태 공급 (AppScope)
//    [4] 공통 위젯 (AppCard, SectionHeader, StatusPill, PhotoThumb, KpiCard ...)
//    [5] 날짜 · 시간 포맷 유틸
//    [6] 로그인 · 회원가입 화면 + 앱 셸 (모드 전환 + 하단 NavigationBar + 광고 배너 자리)
//    [7] 직원 모드 1 — 출근 체크
//    [8] 직원 모드 2 — 현장 일지
//    [9] 관리자 모드 1 — 대시보드
//   [10] 관리자 모드 2 — 직원 출근 (직원별 월별 출근일수)
//   [11] 관리자 모드 3 — 프로젝트 관리
//   [12] 프로젝트 생성 다이얼로그
//
//  ▶ 지금 단계의 특징
//    - Firebase 연동 완료: firebase_core · firebase_auth · cloud_firestore
//      · 설정: lib/firebase_options.dart (프로젝트 smart-site-app-5aae6, 웹)
//      · Firebase 코드는 lib/cloud_backend.dart 에 모아 두었습니다.
//    - 웹 실행(main)에서는 Firebase 를 초기화하고, 로그인한 계정의 업체 자료를
//      Firestore 서브컬렉션에서 실시간(snapshots)으로 구독합니다.
//        companies/{companyId}                 업체 + 업체 코드
//        users/{uid}                           계정(role: owner/employee, companyId)
//        companies/{companyId}/projects        현장
//        companies/{companyId}/attendance      출근 기록
//        companies/{companyId}/daily_logs      현장 일지
//    - 새로고침해도 FirebaseAuth 세션이 남아 있어 로그인 · 업체 · 데이터가 유지됩니다.
//    - 위젯 테스트는 Firebase 를 초기화하지 않고 `SmartSiteApp()` 만 띄웁니다.
//      이때는 AppState 가 인메모리로 동작합니다(데모 시드 + 로컬 가입).
//    - 데모 체험(김민수 · 김대표)은 지금도 인메모리 시드 데이터만 쓰므로
//      Firebase 에 더미 데이터를 쓰지 않습니다.
//    - 현장 사진은 image_picker(갤러리 · 웹 파일 선택)로 고른 뒤 image 패키지로
//      JPEG 재인코딩 · 약 250KB 이하로 압축해(lib/photo_codec.dart) Firestore 에
//      저장합니다. 무료 Firebase(Spark) 에서도 Storage 없이 동작하며,
//        companies/{companyId}/daily_logs/{logId}          메타데이터
//                                /photos/{photoId}         사진 1장 = 문서 1개
//                                   { base64, label, order, createdAt }
//      구조로 저장합니다. (일지 문서는 1MB 제한에 걸리지 않게 가볍게 유지)
//      · 데모 체험은 Firebase 에 쓰지 않고 메모리의 바이트로만 미리보기합니다.
//    - 직원 출근에는 현장 선택이 없습니다. 현장별 인력은 프로젝트의 '배정 인원'
//      (Project.assignedEmployeeNames)으로 관리하고, 현장 일지의 투입 인원 기본값이 됩니다.
//    - 출근은 하루 한 번만 등록합니다. (퇴근 기록은 두지 않습니다)
//      월간 달력에서 날짜를 누르면 바텀시트가 열려 그 날짜의 출근을
//      등록하거나 취소(미출근으로 변경)할 수 있습니다. 과거 날짜는 09:00 출근으로
//      채우고, 아직 오지 않은 날짜는 등록할 수 없다고 안내합니다.
//    - 현장 일지는 [현장 목록] → [일지 작성] 두 화면입니다. 목록에서 현장을
//      누르면 그 현장의 일지 작성 화면으로 들어가고, 상단 뒤로가기로 돌아옵니다.
//    - 화면 맨 아래 NavigationBar 바로 위에 광고 배너 자리(lib/ad_banner.dart 의 AdBannerSlot)가
//      고정되어 있습니다. 광고 ID 는 그 파일의 AdConfig.current 한 곳에만 넣으면 되고,
//      지금은 ID 가 없어 '광고 배너 영역' 미리보기가 자리를 지킵니다.
//    - 로그인 · 가입은 업체(Company) 단위입니다. 사업자가 가입하면 업체 코드가
//      발급되어 그 업체의 빈 공간이 열리고, 직원은 업체 코드를 넣어 같은 업체로
//      들어옵니다. 데이터는 업체별로 나뉘어 있고, 지금 로그인한 업체의 것만 보입니다.
//    - 업체 코드 옆 복사 버튼은 코드가 아니라 **초대 링크**
//      (`.../smart-site-app/?code=SITE-1234`)를 복사합니다. 링크를 연 직원은
//      회원가입 → 직원 탭에 업체 코드가 미리 채워진 채로 열립니다.
//      (lib/invite_link.dart · Google 가입 마무리 화면까지 이어집니다)
//    - 사업자 가입에는 사업자등록번호(10자리)를 받습니다. 국세청 체크섬으로
//      오타 · 가짜 번호를 가입 전에 걸러내고, 공공데이터포털 키가 있으면
//      계속사업자 / 휴업 / 폐업 상태까지 조회합니다. (lib/business_lookup.dart)
//    - 관리자 모드는 [대시보드] · [직원 출근] · [프로젝트] 세 탭입니다.
//      [직원 출근] 에서 달을 골라 직원별 출근일수를 리스트로 보고, 직원을 누르면
//      그 달 출근 날짜를 확인합니다. 직원 모드의 출근 등록/취소가 즉시 반영됩니다.
//    - 날짜 선택기(showDatePicker)는 기본이 영어입니다. 한국어로 바꾸려면
//      pubspec.yaml 에 flutter_localizations 를 추가하고 MaterialApp 에
//      localizationsDelegates / supportedLocales(locale: Locale('ko')) 를 지정하세요.
// =============================================================================

import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import 'ad_banner.dart';
import 'business_lookup.dart';
import 'cloud_backend.dart';
import 'invite_link.dart';
import 'photo_codec.dart';

Future<void> main() async {
  // Firebase 를 쓰려면 Flutter 바인딩이 먼저 준비되어 있어야 합니다.
  WidgetsFlutterBinding.ensureInitialized();

  CloudBackend? cloud;
  String? cloudInitError;
  try {
    cloud = await CloudBackend.initialize();
  } catch (error) {
    // 초기화에 실패해도 데모 체험 · 로컬 가입은 그대로 쓸 수 있게 앱은 띄웁니다.
    cloudInitError = '$error';
    debugPrint('Firebase 초기화 실패: $error');
  }

  runApp(SmartSiteApp(cloud: cloud, cloudInitError: cloudInitError));
}

// -----------------------------------------------------------------------------
// [1] 테마 · 공통 색상
// -----------------------------------------------------------------------------

/// 앱 전체의 기준 색. 현장 앱답게 차분한 딥블루를 씁니다.
const Color kSeedColor = Color(0xFF14539A);

/// 출근 상태 색 — 달력 점·배지에서 같은 의미로 씁니다.
/// (출근 완료 = 초록 : StatusPill 과 같은 규칙)
const Color kAttendanceColor = Color(0xFF1E9E6A);

/// 보조 강조색 — 출근이 관리자 화면에 반영된 상태를 나타낼 때 씁니다.
const Color kReflectedColor = Color(0xFF2C7BE5);

/// 과거 날짜에 출근을 등록할 때 채우는 기본 출근 시각 (09:00)
const Duration kDefaultCheckInOffset = Duration(hours: 9);

/// 현장 사진 샘플 썸네일에 쓰는 그라데이션 팔레트 (실제 사진 대신 쓰는 임시 표현)
const List<List<Color>> kPhotoPalettes = <List<Color>>[
  <Color>[Color(0xFF3C6E9E), Color(0xFF9BBCDA)],
  <Color>[Color(0xFF8A6A3B), Color(0xFFD6BD95)],
  <Color>[Color(0xFF4A6350), Color(0xFFAEC7B0)],
  <Color>[Color(0xFF6B5B7B), Color(0xFFC2B3D1)],
  <Color>[Color(0xFF8C4A3C), Color(0xFFDDAE9D)],
  <Color>[Color(0xFF3E5A63), Color(0xFFA8C2C8)],
];

/// 팔레트와 짝을 이루는 아이콘 (공사 현장 느낌)
const List<IconData> kPhotoIcons = <IconData>[
  Icons.construction_rounded,
  Icons.layers_rounded,
  Icons.warehouse_rounded,
  Icons.fence_rounded,
  Icons.health_and_safety_rounded,
  Icons.plumbing_rounded,
];

/// 샘플 사진 캡션 후보
const List<String> kSamplePhotoCaptions = <String>[
  '기초 철근 배근',
  '콘크리트 타설',
  '자재 적치 상태',
  '거푸집 조립',
  '안전 점검',
  '배관 · 전기 작업',
];

/// 밝은 테마 하나만 사용합니다. (다크 테마는 이후 확장 지점)
ThemeData buildAppTheme() {
  final ColorScheme scheme = ColorScheme.fromSeed(
    seedColor: kSeedColor,
    brightness: Brightness.light,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: const Color(0xFFF2F4F8),
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: TextStyle(
        color: scheme.onSurface,
        fontSize: 20,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.4,
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      indicatorColor: scheme.primaryContainer,
      elevation: 0,
      height: 68,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surfaceContainerHighest,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: scheme.primary, width: 1.6),
      ),
    ),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
    ),
    dividerTheme: DividerThemeData(
      color: scheme.outlineVariant,
      thickness: 1,
      space: 1,
    ),
  );
}

class SmartSiteApp extends StatefulWidget {
  const SmartSiteApp({
    super.key,
    this.cloud,
    this.cloudInitError,
    this.googleAuth,
    this.initialUri,
  });

  /// Firebase 백엔드 — 웹 실행에서는 main() 이 넘겨 줍니다.
  /// 위젯 테스트에서는 null 이라 Firebase 없이(in-memory) 돌아갑니다.
  final CloudBackend? cloud;

  /// Firebase 초기화가 실패했을 때의 메시지 (로그인 화면에 안내)
  final String? cloudInitError;

  /// Google 로그인 창 클라이언트 — 웹 실행에서는 [cloud] 가 그 역할을 하고,
  /// 위젯 테스트에서는 가짜 구현을 넘겨 Google 가입 흐름을 확인합니다.
  final GoogleAuthClient? googleAuth;

  /// 앱을 처음 연 주소 — 초대 링크(`?code=업체코드`)를 읽을 때 씁니다.
  /// 넘기지 않으면 지금 열려 있는 주소([Uri.base])를 읽습니다.
  /// (위젯 테스트에서 초대 링크를 흉내 낼 때만 넘깁니다)
  final Uri? initialUri;

  @override
  State<SmartSiteApp> createState() => _SmartSiteAppState();
}

class _SmartSiteAppState extends State<SmartSiteApp> {
  // 앱이 살아 있는 동안 유지되는 단일 상태 객체.
  late final AppState _state = AppState(
    cloud: widget.cloud,
    cloudInitError: widget.cloudInitError,
    googleAuth: widget.googleAuth,
    initialUri: widget.initialUri,
  );

  @override
  void initState() {
    super.initState();
    // 새로고침 · 앱 재시작 시 Firebase 에 남아 있는 로그인으로 세션을 복원합니다.
    unawaited(_state.bootstrap());
  }

  @override
  void dispose() {
    _state.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '오늘도 출근',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: AppScope(
        state: _state,
        child: const AuthGate(),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// [2] 모델
// -----------------------------------------------------------------------------

/// 상단에서 전환하는 두 가지 앱 모드
enum AppMode { employee, admin }

/// 프로젝트(현장) 상태
enum ProjectStatus {
  active('진행중'),
  completed('완료');

  const ProjectStatus(this.label);
  final String label;
}

/// 현장(프로젝트)
class Project {
  const Project({
    required this.id,
    required this.name,
    required this.address,
    required this.client,
    required this.startDate,
    this.status = ProjectStatus.active,
    this.assignedEmployeeNames = const <String>[],
  });

  final String id;
  final String name;
  final String address;
  final String client;

  /// 현장 시작일.
  ///
  /// 시작일이 없던 예전 문서는 null 로 두고, 화면에서는
  /// [AppState.startDateOf] 가 createdAt · 첫 일지 날짜 순으로 채워 보여 줍니다.
  final DateTime? startDate;
  final ProjectStatus status;

  /// 이 현장에 배정된 회사 직원 이름.
  /// 출근할 때 고르는 값이 아니라, 프로젝트 상세에서 인원을 골라 넣고 빼는 값입니다.
  /// 현장 일지를 쓸 때 이 현장을 고르면 투입 인원 기본값으로 채워집니다.
  final List<String> assignedEmployeeNames;

  bool get isActive => status == ProjectStatus.active;

  Project copyWith({
    String? name,
    String? address,
    String? client,
    DateTime? startDate,
    ProjectStatus? status,
    List<String>? assignedEmployeeNames,
  }) {
    return Project(
      id: id,
      name: name ?? this.name,
      address: address ?? this.address,
      client: client ?? this.client,
      startDate: startDate ?? this.startDate,
      status: status ?? this.status,
      assignedEmployeeNames:
          assignedEmployeeNames ?? this.assignedEmployeeNames,
    );
  }
}

/// 출근 기록 한 건.
///
/// 직원은 하루에 한 번 '출근'만 등록합니다. (퇴근 기록은 두지 않습니다)
/// 직원은 출근할 때 현장을 고르지 않습니다. 근무 현장과 투입 인원은
/// 프로젝트 배정(Project.assignedEmployeeNames)과 현장 일지에서 관리합니다.
class AttendanceRecord {
  const AttendanceRecord({
    required this.id,
    required this.employeeName,
    required this.checkIn,
  });

  final String id;
  final String employeeName;
  final DateTime checkIn;
}

/// 현장 사진 한 장.
///
/// - [bytes] : 실제 사진 바이트 (고른 직후 압축한 JPEG · Firestore 에서 읽어 온 사진)
/// - [url]   : 예전 문서의 Firebase Storage 다운로드 주소 (호환용)
/// 둘 다 없으면 예전처럼 팔레트 인덱스로 그리는 샘플 사진입니다.
class SitePhoto {
  const SitePhoto({
    required this.id,
    required this.caption,
    required this.paletteIndex,
    this.bytes,
    this.url,
  });

  /// Firestore `photos` 서브컬렉션 문서 → 화면용 사진
  /// (base64 를 디코딩해 [bytes] 로 담습니다)
  factory SitePhoto.fromCloudPhoto(CloudLogPhoto photo, {int? paletteIndex}) {
    return SitePhoto(
      id: photo.id,
      caption: photo.label,
      paletteIndex: paletteIndex ?? photo.order,
      bytes: photo.bytes.isEmpty ? null : photo.bytes,
    );
  }

  final String id;

  /// 사진 설명 = Firestore `photos` 문서의 label
  final String caption;
  final int paletteIndex;
  final Uint8List? bytes;
  final String? url;

  /// 실제 사진(압축된 바이트 또는 예전 Storage 주소)이 있는지
  bool get hasImage => bytes != null || (url != null && url!.isNotEmpty);

  /// 일지 문서(`daily_logs/{logId}.photos[]`)에 남길 메타데이터 한 줄
  /// — 사진 데이터(base64)는 여기에 넣지 않습니다. (1MB 문서 제한 회피)
  Map<String, dynamic> toMetadataMap() => <String, dynamic>{
        'id': id,
        'caption': caption,
        'paletteIndex': paletteIndex,
        if (hasImage) 'hasPhoto': true,
        if (url != null && url!.isNotEmpty) 'url': url,
      };

  /// 업로드가 끝난 사진에 다운로드 주소를 붙인 복사본 (예전 Storage 문서 호환)
  SitePhoto withUrl(String downloadUrl) => SitePhoto(
        id: id,
        caption: caption,
        paletteIndex: paletteIndex,
        bytes: bytes,
        url: downloadUrl,
      );
}

/// 사진 선택기 — 웹에서는 파일 선택 창, 모바일에서는 갤러리가 열립니다.
///
/// image_picker 에도 긴 변 1024px · 품질 70 으로 줄여 달라고 요청하지만,
/// 웹 브라우저(image_picker_for_web)는 이 옵션을 무시하므로 고른 뒤
/// [compressPhotoToJpeg] 로 한 번 더 JPEG 압축을 보장합니다.
///
/// 위젯 테스트에서는 [override] 에 가짜 파일을 돌려주는 함수를 넣어
/// 실제 파일 선택 창 없이 같은 화면 흐름을 검사할 수 있습니다.
class PhotoPickerService {
  const PhotoPickerService._();

  @visibleForTesting
  static Future<List<XFile>> Function()? override;

  static Future<List<XFile>> pickImages() async {
    final Future<List<XFile>> Function()? overrideFn = override;
    if (overrideFn != null) return overrideFn();
    final ImagePicker picker = ImagePicker();
    return picker.pickMultiImage(
      maxWidth: kPhotoMaxEdge.toDouble(),
      maxHeight: kPhotoMaxEdge.toDouble(),
      imageQuality: 70,
    );
  }
}

/// Firestore `daily_logs` 문서의 `photos` 배열(메타데이터)과 `photoLabels` ·
/// `photoUrls` 를 합쳐 화면용 [SitePhoto] 목록으로 만듭니다.
/// (예전 Storage 문서 · 새 Firestore 사진 문서 모두 호환 — 실제 사진 바이트는
/// 일지 아래 `photos` 서브컬렉션에서 읽어 [mergeStoredPhotos] 로 합칩니다)
List<SitePhoto> sitePhotosFromCloud(
  List<dynamic> rawPhotos,
  List<String> photoUrls, {
  List<String> labels = const <String>[],
}) {
  final List<SitePhoto> photos = <SitePhoto>[];
  for (int i = 0; i < rawPhotos.length; i++) {
    final dynamic item = rawPhotos[i];
    if (item is! Map) continue;
    final String ownUrl = (item['url'] as String?) ?? '';
    final String url =
        ownUrl.isNotEmpty ? ownUrl : (i < photoUrls.length ? photoUrls[i] : '');
    final String caption = (item['caption'] as String?) ??
        (i < labels.length ? labels[i] : '');
    photos.add(
      SitePhoto(
        id: (item['id'] as String?) ?? 'photo-$i',
        caption: caption,
        paletteIndex: (item['paletteIndex'] as num?)?.toInt() ?? i,
        url: url.isEmpty ? null : url,
      ),
    );
  }
  // photos 배열이 비어 있고 photoLabels / photoUrls 만 있는 문서도 보이게 합니다.
  if (photos.isEmpty) {
    final int count =
        labels.length > photoUrls.length ? labels.length : photoUrls.length;
    for (int i = 0; i < count; i++) {
      photos.add(
        SitePhoto(
          id: 'photo-url-$i',
          caption: i < labels.length ? labels[i] : '현장 사진 ${i + 1}',
          paletteIndex: i,
          url: i < photoUrls.length ? photoUrls[i] : null,
        ),
      );
    }
  }
  return photos;
}

/// 일지 문서의 메타데이터 사진 목록과 `photos` 서브컬렉션에서 읽은 실제 사진을
/// id 기준으로 합칩니다. (실제 사진 바이트가 있는 쪽을 우선)
List<SitePhoto> mergeStoredPhotos(
  List<SitePhoto> metadata,
  List<SitePhoto> stored,
) {
  if (stored.isEmpty) return metadata;
  final Map<String, SitePhoto> storedById = <String, SitePhoto>{
    for (final SitePhoto photo in stored) photo.id: photo,
  };
  final Set<String> used = <String>{};
  final List<SitePhoto> merged = <SitePhoto>[];
  for (final SitePhoto item in metadata) {
    final SitePhoto? found = storedById[item.id];
    if (found == null) {
      merged.add(item);
      continue;
    }
    used.add(found.id);
    merged.add(
      SitePhoto(
        id: item.id,
        caption: item.caption.isNotEmpty ? item.caption : found.caption,
        paletteIndex: item.paletteIndex,
        bytes: found.bytes ?? item.bytes,
        url: item.url,
      ),
    );
  }
  for (final SitePhoto photo in stored) {
    if (used.contains(photo.id)) continue;
    merged.add(photo);
  }
  return merged;
}

/// 사진 설명(캡션) 만들기 — 파일 이름에서 확장자를 떼고 24자로 줄입니다.
///
/// 웹(image_picker_for_web)은 maxWidth/quality 로 줄일 때 파일 이름에
/// `scaled_` 를 붙여 주므로, 그 접두어는 떼어 내 이름만 남깁니다.
/// 이름을 읽을 수 없으면 "현장 사진 N".
String photoCaptionFromFileName(String fileName, int index) {
  final String base = fileName.split('/').last.split('\\').last.trim();
  final int dot = base.lastIndexOf('.');
  String name = (dot > 0 ? base.substring(0, dot) : base).trim();
  if (name.toLowerCase().startsWith('scaled_')) {
    name = name.substring('scaled_'.length).trim();
  }
  if (name.isEmpty) return '현장 사진 $index';
  return name.length > 24 ? name.substring(0, 24) : name;
}

/// Firestore `daily_logs/{logId}` 문서에 쓰는 필드 — 사진은 메타데이터만 담습니다.
/// (사진 데이터는 `daily_logs/{logId}/photos/{photoId}` 문서 각각에 들어갑니다)
Map<String, dynamic> siteLogDocumentData(SiteLog log) => <String, dynamic>{
      'projectId': log.projectId,
      'date': log.date,
      'author': log.author,
      'workerCount': log.workerCount,
      'workerNames': log.workerNames,
      'materials': <Map<String, dynamic>>[
        for (final MaterialUsage m in log.materials)
          <String, dynamic>{
            'name': m.name,
            'quantity': m.quantity,
            'unit': m.unit,
          },
      ],
      // 사진 메타데이터 — 사진 본문(base64)은 여기 들어가지 않습니다.
      'photoCount': log.photos.length,
      'photoLabels': <String>[for (final SitePhoto p in log.photos) p.caption],
      'photos': <Map<String, dynamic>>[
        for (final SitePhoto p in log.photos) p.toMetadataMap(),
      ],
      'memo': log.memo,
      'createdAt': log.createdAt,
    };

/// 자재 사용내역 한 줄
class MaterialUsage {
  const MaterialUsage({
    required this.name,
    required this.quantity,
    required this.unit,
  });

  final String name;
  final double quantity;
  final String unit;

  /// 12.0 → "12", 3.5 → "3.5"
  String get quantityText {
    if (quantity == quantity.roundToDouble()) {
      return quantity.toStringAsFixed(0);
    }
    return quantity.toStringAsFixed(1);
  }

  /// "시멘트 40포"
  String get label => '$name $quantityText$unit';
}

/// 현장 일지 한 건
class SiteLog {
  const SiteLog({
    required this.id,
    required this.projectId,
    required this.date,
    required this.author,
    required this.workerCount,
    required this.createdAt,
    this.workerNames = const <String>[],
    this.materials = const <MaterialUsage>[],
    this.photos = const <SitePhoto>[],
    this.memo = '',
  });

  final String id;
  final String projectId;

  /// 작업 날짜 (일지의 대상 날짜)
  final DateTime date;
  final String author;
  final int workerCount;
  final List<String> workerNames;
  final List<MaterialUsage> materials;
  final List<SitePhoto> photos;
  final String memo;

  /// 실제 저장 시각 (정렬용)
  final DateTime createdAt;

  /// 사진 목록만 바꾼 복사본 (Firestore 사진 서브 컬렉션을 읽어 왔을 때)
  SiteLog withPhotos(List<SitePhoto> photos) => SiteLog(
        id: id,
        projectId: projectId,
        date: date,
        author: author,
        workerCount: workerCount,
        workerNames: workerNames,
        materials: materials,
        photos: List<SitePhoto>.unmodifiable(photos),
        memo: memo,
        createdAt: createdAt,
      );
}

/// 일자별 투입 인원 한 줄 — 프로젝트 상세 시트에서 날짜별 인원을 보여 줍니다.
///
/// 현장 일지(작성자 · 투입 인원)를 날짜별로 모으고, 아직 일지가 없는 오늘은
/// 프로젝트 배정 인원으로 한 줄을 만듭니다.
class DailyWorkforce {
  const DailyWorkforce({
    required this.day,
    required this.names,
    required this.logCount,
    required this.reportedWorkerCount,
    required this.hasLog,
  });

  /// 그 날짜 (연·월·일)
  final DateTime day;

  /// 그 날 투입된 사람 이름 — 배정 인원(오늘) → 일지 작성자 → 일지 투입 인원 순, 중복 제거
  final List<String> names;

  /// 그 날 등록된 일지 수
  final int logCount;

  /// 일지에 적힌 총 투입 인원 (일지가 여러 건이면 가장 큰 값)
  final int reportedWorkerCount;

  /// 그 날 일지가 있는지 (없으면 배정 인원만 있는 오늘 줄)
  final bool hasLog;

  /// 그 날의 인원수 — 일지에 적힌 투입 인원과 이름이 등록된 사람 중 큰 값.
  /// (일지에서 이름을 다 적지 않고 총 인원만 올린 경우에도 인원수가 맞습니다)
  int get workerCount =>
      reportedWorkerCount > names.length ? reportedWorkerCount : names.length;
}

/// 직원 정보
class Employee {
  const Employee({required this.name, required this.role});

  final String name;
  final String role;
}

/// 계정 역할 — 사업자(관리자)와 직원
enum UserRole {
  owner('사업자', '관리자'),
  employee('직원', '직원');

  const UserRole(this.label, this.workspaceLabel);

  /// 가입 화면에서 쓰는 이름 (사업자 / 직원)
  final String label;

  /// 업체 안에서 부르는 이름 (관리자 / 직원)
  final String workspaceLabel;

  bool get isOwner => this == UserRole.owner;
}

/// 업체 — 직원 · 프로젝트 · 출근기록 · 현장 일지가 모두 이 업체 단위로 나뉩니다.
class Company {
  const Company({
    required this.id,
    required this.name,
    required this.code,
    required this.ownerName,
    required this.createdAt,
    this.businessNumber = '',
  });

  final String id;
  final String name;

  /// 직원이 가입할 때 입력하는 업체 코드 (예: TEST-0000)
  final String code;
  final String ownerName;
  final DateTime createdAt;

  /// 사업자등록번호 (숫자 10자리 · 예: `1248100998`).
  /// 사업자 가입 때 받아 Firestore companies/{companyId} 에도 저장합니다.
  /// 예전 문서 · 로컬 가입은 빈 문자열입니다.
  final String businessNumber;

  /// `124-81-00998` 처럼 보여 줄 때 쓰는 표기 (없으면 빈 문자열)
  String get businessNumberLabel =>
      businessNumber.isEmpty ? '' : formatBusinessNumber(businessNumber);
}

/// 로그인 계정 — 한 사람은 하나의 업체에 속합니다.
class Account {
  const Account({
    required this.id,
    required this.loginId,
    required this.name,
    required this.role,
    required this.companyId,
    this.jobTitle = '',
    this.isDemo = false,
    this.hasAdminAccess = false,
  });

  final String id;

  /// 로그인에 쓰는 아이디 (이메일 또는 휴대폰 번호)
  final String loginId;
  final String name;
  final UserRole role;
  final String companyId;

  /// 직책 (직원 계정에서만 씀 · 예: 철근 · 콘크리트)
  final String jobTitle;

  /// 데모 체험용 계정인지 — 체험 계정에서만 직원/관리자 화면을 오갈 수 있습니다.
  final bool isDemo;

  /// 사업자가 이 직원에게 준 관리자 권한 (Firestore users/{uid}.hasAdminAccess)
  /// — 사업자(role.isOwner)는 이 값과 상관없이 항상 관리자 화면을 씁니다.
  final bool hasAdminAccess;

  /// 관리자 화면(대시보드 · 직원 출근 · 프로젝트)을 쓸 수 있는 계정인지
  bool get canUseAdminWorkspace => role.isOwner || hasAdminAccess;

  /// 관리자 권한만 바꾼 새 계정 값 (권한 설정에서 즉시 반영할 때 씁니다)
  Account copyWith({bool? hasAdminAccess}) => Account(
        id: id,
        loginId: loginId,
        name: name,
        role: role,
        companyId: companyId,
        jobTitle: jobTitle,
        isDemo: isDemo,
        hasAdminAccess: hasAdminAccess ?? this.hasAdminAccess,
      );
}

/// 업체 구성원 한 명 — '직원 관리자 권한 설정' 화면의 한 줄.
///
/// [uid] 는 Firestore users/{uid} 문서 id 입니다. (데모 · 인메모리 모드에서는
/// 메모리 안의 계정 id, 계정 없이 명단에만 있는 직원은 `local:이름`)
class CompanyMember {
  const CompanyMember({
    required this.uid,
    required this.name,
    required this.email,
    required this.jobTitle,
    required this.isOwner,
    required this.hasAdminAccess,
  });

  final String uid;
  final String name;
  final String email;
  final String jobTitle;
  final bool isOwner;
  final bool hasAdminAccess;

  /// 관리자 화면을 쓸 수 있는지 (사업자이거나 권한을 받은 직원)
  bool get canUseAdminWorkspace => isOwner || hasAdminAccess;

  /// 목록에 보여 줄 직책 — 사업자는 '사업자'
  String get roleLabel {
    if (isOwner) return '사업자';
    return jobTitle.isEmpty ? '직원' : jobTitle;
  }
}

/// 가입 결과 — 실패하면 [error] 에 안내 문구가 담깁니다.
class SignupResult {
  const SignupResult.success(this.account, this.company) : error = null;

  const SignupResult.failure(this.error)
      : account = null,
        company = null;

  final Account? account;
  final Company? company;
  final String? error;

  bool get isSuccess => account != null;
}

/// 한 업체가 가진 모든 데이터 — 업체마다 따로 보관합니다.
///
/// 사업자가 새로 가입하면 빈 [CompanyWorkspace] 가 하나 생기고,
/// 그 업체의 직원 · 프로젝트 · 출근 · 일지만 그 공간에 쌓입니다.
class CompanyWorkspace {
  CompanyWorkspace();

  final List<Project> projects = <Project>[];
  final List<SiteLog> logs = <SiteLog>[];
  final List<AttendanceRecord> attendance = <AttendanceRecord>[];
  final List<Employee> employees = <Employee>[];
}

// -----------------------------------------------------------------------------
// [3] 상태 (AppState — 인메모리 + Firestore) + 상태 공급
// -----------------------------------------------------------------------------

/// 앱의 모든 데이터와 동작을 한 곳에 모은 상태 객체.
///
/// 화면에서는 `AppScope.of(context)` 로 꺼내 쓰고, 상태가 바뀌면
/// notifyListeners() 덕분에 화면이 자동으로 다시 그려집니다.
class AppState extends ChangeNotifier {
  AppState({
    CloudBackend? cloud,
    String? cloudInitError,
    GoogleAuthClient? googleAuth,
    Uri? initialUri,
    BusinessRegistryClient? businessRegistry,
  })  : _cloud = cloud,
        cloudInitError = cloudInitError,
        // 웹 실행에서는 CloudBackend 가 Google 로그인 창 역할도 합니다.
        _googleAuth = googleAuth ?? cloud,
        // 초대 링크(`?code=업체코드`)로 들어왔으면 코드를 기억해 두었다가
        // 로그인 전 회원가입 → 직원 화면에 미리 채워 줍니다.
        inviteCode = inviteCodeFromUri(initialUri ?? Uri.base),
        _businessRegistry = businessRegistry ?? BusinessRegistryClient(),
        _sessionReady = cloud == null ||
            cloudInitError != null ||
            cloud.currentUid == null {
    _seedDemoCompany();
  }

  // ── Firebase 백엔드 ───────────────────────────────────────────────────────

  /// Firebase Auth · Firestore 백엔드. null 이면 인메모리 모드(테스트 · 데모).
  final CloudBackend? _cloud;

  /// Google 로그인 창 클라이언트 (웹에서는 [_cloud], 테스트에서는 가짜 구현)
  final GoogleAuthClient? _googleAuth;

  /// 초대 링크(`?code=업체코드`)로 앱을 열었을 때의 업체 코드 (없으면 null).
  ///
  /// 로그인 전 화면이 이 값을 읽어 `회원가입 → 직원` 탭과 업체 코드 칸을 미리 채웁니다.
  /// (이미 로그인된 상태라면 지금 세션을 그대로 씁니다)
  final String? inviteCode;

  /// 사업자등록번호 상태조회 클라이언트 (공공데이터포털 국세청 API)
  /// — 서비스 키가 없으면 체크섬 검증까지만 합니다. (lib/business_lookup.dart)
  final BusinessRegistryClient _businessRegistry;

  /// Google 계정으로 로그인할 수 있는 환경인지 — 로그인 화면의 Google 버튼 노출 여부
  bool get canUseGoogleSignIn => _googleAuth != null;

  /// Google 인증은 끝났지만 `users/{uid}` 문서가 없어
  /// `Google 가입 마무리` 화면을 기다리는 계정 (없으면 null)
  GoogleAuthUser? _pendingGoogleUser;
  GoogleAuthUser? get pendingGoogleUser => _pendingGoogleUser;

  /// Firebase 초기화 실패 메시지 (로그인 화면 안내용)
  final String? cloudInitError;

  /// 앱 시작 시 저장된 로그인 세션을 다 읽었는지 — false 이면 스플래시를 보여 줍니다.
  bool _sessionReady;
  bool get sessionReady => _sessionReady;

  /// 실행 중인 Firestore 실시간 구독 (로그아웃 시 취소)
  final List<StreamSubscription<dynamic>> _cloudSubscriptions =
      <StreamSubscription<dynamic>>[];

  /// Firestore 실시간 구독이 돌고 있는 업체 id (중복 구독 방지)
  String? _liveCompanyId;

  /// 일지 id → `daily_logs/{logId}/photos` 서브컬렉션에서 읽어 온 사진 목록
  /// (새로고침해도 썸네일이 그대로 보이도록 한 번 읽은 사진을 캐싱합니다)
  final Map<String, List<SitePhoto>> _logPhotoCache =
      <String, List<SitePhoto>>{};

  /// Firestore users 컬렉션에서 읽은 우리 업체 구성원 (권한 설정 화면 목록)
  final List<CompanyMember> _cloudMembers = <CompanyMember>[];

  /// 인메모리(데모 · 테스트) 모드에서 계정 없이 명단에만 있는 직원의 관리자 권한
  final Map<String, bool> _localAdminAccess = <String, bool>{};

  /// 지금 사진을 읽는 중인 일지 id (같은 일지에 중복 요청 방지)
  final Set<String> _logPhotosLoading = <String>{};

  /// Firestore 쓰기 · 읽기에서 생긴 마지막 오류 문구 (있으면 화면에 안내)
  String? cloudMessage;

  /// Firebase 를 쓰는 실행인지 (웹 실행)
  bool get isCloudMode => _cloud != null;

  /// 지금 로그인한 계정이 Firestore 에 자료를 쓰는 실제 계정인지
  /// — 데모 계정과 로컬(테스트) 계정은 메모리에만 저장합니다.
  bool get isCloudSession {
    final Account? account = _currentAccount;
    return _cloud != null && account != null && !account.isDemo;
  }

  // ── 데모 업체 · 데모 계정 ─────────────────────────────────────────────

  /// 원클릭 체험용 업체 코드 (로그인 화면의 '데모로 둘러보기' 가 씁니다)
  static const String demoCompanyCode = 'TEST-0000';
  static const String demoOwnerName = '김대표';
  static const String demoEmployeeName = '김민수';

  /// 로그인 화면에서 안내하는 데모 계정 아이디
  static const String demoOwnerLoginId = 'demo';
  static const String demoEmployeeLoginId = 'minsu';

  final List<Company> companies = <Company>[];
  final List<Account> accounts = <Account>[];

  /// 업체 id → 그 업체의 데이터 공간
  final Map<String, CompanyWorkspace> _workspaces = <String, CompanyWorkspace>{};

  Account? _currentAccount;
  CompanyWorkspace? _scratchWorkspace;

  int _sequence = 1000;
  String _nextId(String prefix) => '$prefix-${_sequence++}';

  // ── 로그인 · 업체 ───────────────────────────────────────────────────────────

  Account? get currentAccount => _currentAccount;
  bool get isLoggedIn => _currentAccount != null;

  UserRole get currentRole => _currentAccount?.role ?? UserRole.employee;

  /// 체험 계정으로 들어와 있는지 — 직원/관리자 화면 전환 허용 여부에 씁니다.
  bool get isDemoSession => _currentAccount?.isDemo ?? false;

  /// 지금 로그인한 사람이 관리자 화면을 쓸 수 있는지
  /// (사업자이거나, 사업자에게 관리자 권한을 받은 직원)
  bool get canUseAdminWorkspace => _currentAccount?.canUseAdminWorkspace ?? false;

  /// 직원 관리자 권한 설정을 바꿀 수 있는 사람인지 — 사업자만 가능합니다.
  bool get canManageAdminPermissions => _currentAccount?.role.isOwner ?? false;

  Company? get currentCompany {
    final Account? account = _currentAccount;
    if (account == null) return null;
    return companyById(account.companyId);
  }

  /// 지금 로그인한 사람 이름 — 직원 모드 화면들이 씁니다.
  String get currentUserName => _currentAccount?.name ?? demoEmployeeName;

  /// 지금 로그인한 사람의 직책 (없으면 빈 문자열)
  String get currentJobTitle => _currentAccount?.jobTitle ?? '';

  Company? companyById(String id) {
    for (final Company c in companies) {
      if (c.id == id) return c;
    }
    return null;
  }

  /// 업체 코드로 업체 찾기 — 직원 가입 화면의 실시간 확인에 씁니다.
  /// 대소문자 · 공백 · 하이픈표기는 구분하지 않습니다.
  Company? companyByCode(String code) {
    final String normalized = _normalizeCompanyCode(code);
    if (normalized.isEmpty) return null;
    for (final Company c in companies) {
      if (_normalizeCompanyCode(c.code) == normalized) return c;
    }
    return null;
  }

  static String _normalizeCompanyCode(String code) =>
      code.replaceAll(RegExp(r'\s'), '').toUpperCase();

  /// 로컬(Firebase 없이) 가입 계정의 비밀번호 — 위젯 테스트 · 오프라인용입니다.
  /// 실제 웹 실행에서는 Firebase Auth 가 비밀번호를 보관합니다.
  final Map<String, String> _localPasswords = <String, String>{};

  // ── 앱 시작 · 세션 복원 ──────────────────────────────────────────────

  /// 앱 시작(새로고침 포함) 시, Firebase 에 남아 있는 로그인으로 세션을 복원합니다.
  /// `FirebaseAuth.instance.currentUser` 가 있으면 users/{uid} 와 그 업체의 데이터를
  /// 다시 읽어 로그인 상태로 시작합니다.
  Future<void> bootstrap() async {
    final CloudBackend? cloud = _cloud;
    if (cloud == null) {
      _sessionReady = true;
      notifyListeners();
      return;
    }
    // 팝업이 막혀 리디렉션 방식으로 Google 로그인한 화면이면 그 결과를 먼저 받습니다.
    // (이때 users/{uid} 가 없으면 바로 가입 마무리 화면으로 넘어갑니다)
    try {
      final GoogleAuthUser? redirected =
          await _googleAuth?.takeGoogleRedirectResult();
      if (redirected != null) {
        cloudMessage = await _enterWithGoogleUser(redirected);
        _sessionReady = true;
        notifyListeners();
        return;
      }
    } catch (error) {
      cloudMessage = _cloudMessageOf(error);
      debugPrint('Google 리디렉션 로그인 실패: $error');
    }
    try {
      final CloudSession? session = await cloud.restoreSession();
      if (session != null) {
        _registerCloudCompany(session.company);
        _currentAccount = _accountFromCloud(session.account);
        _attachCloudCompany(session.account.companyId);
      }
    } catch (error) {
      cloudMessage = _cloudMessageOf(error);
      debugPrint('세션 복원 실패: $error');
    }
    _sessionReady = true;
    notifyListeners();
  }

  /// 이메일 · 비밀번호 로그인. 실패하면 화면에 보여줄 안내 문구를 돌려줍니다.
  Future<String?> signInWithPassword({
    required String email,
    required String password,
  }) async {
    final String mail = email.trim();
    if (mail.isEmpty) return '이메일을 입력해 주세요.';
    if (password.isEmpty) return '비밀번호를 입력해 주세요.';

    final CloudBackend? cloud = _cloud;
    if (cloud == null) {
      // 인메모리 모드 — 이 앱에서 가입한 계정의 이메일 · 비밀번호로 로그인
      final Account? account = _accountByLoginId(mail);
      if (account == null) {
        return '등록된 계정을 찾을 수 없습니다. 가입할 때 쓴 이메일을 확인해 주세요.';
      }
      if (account.isDemo) {
        return '데모 계정입니다. 로그인 화면 아래 데모 버튼으로 들어가 주세요.';
      }
      final String? saved = _localPasswords[account.loginId.toLowerCase()];
      if (saved != password) {
        return '이메일 또는 비밀번호가 올바르지 않습니다.';
      }
      startSession(account);
      return null;
    }

    try {
      final CloudSession session =
          await cloud.signIn(email: mail, password: password);
      _registerCloudCompany(session.company);
      startSession(_accountFromCloud(session.account));
      return null;
    } on CloudException catch (error) {
      return error.message;
    } catch (error) {
      return friendlyFirestoreError(error);
    }
  }

  /// Google 계정으로 로그인합니다.
  ///
  /// · 이미 가입한 Google 계정 → 바로 그 업체 화면으로 들어갑니다.
  /// · 처음 로그인한 Google 계정 → [pendingGoogleUser] 가 채워지고,
  ///   로그인 화면은 `Google 가입 마무리` 화면을 보여 줍니다.
  /// · 사용자가 창을 닫으면 null (안내 없이 버튼만 돌아옵니다)
  /// · 실패하면 화면에 보여 줄 안내 문구
  Future<String?> signInWithGoogle() async {
    final GoogleAuthClient? client = _googleAuth;
    if (client == null) {
      return '이 환경에서는 Google 로그인을 쓸 수 없습니다. 이메일로 로그인해 주세요.';
    }
    final GoogleAuthUser? googleUser;
    try {
      googleUser = await client.signInWithGoogle();
    } on CloudException catch (error) {
      return error.message;
    } catch (error) {
      return friendlyFirestoreError(error);
    }
    if (googleUser == null) return null; // 취소 · 리디렉션으로 이동 중
    return _enterWithGoogleUser(googleUser);
  }

  /// Google 인증을 마친 계정으로 세션을 열거나(이미 가입), 가입 마무리를 예약합니다.
  Future<String?> _enterWithGoogleUser(GoogleAuthUser googleUser) async {
    final CloudBackend? cloud = _cloud;
    if (cloud == null) {
      // 인메모리(테스트) 모드 — 같은 이메일로 가입한 계정이 있으면 바로 들어갑니다.
      final Account? existing = _accountByLoginId(googleUser.email);
      if (existing != null) {
        startSession(existing);
        return null;
      }
      _pendingGoogleUser = googleUser;
      notifyListeners();
      return null;
    }
    try {
      final CloudSession? session = await cloud.loadGoogleSession();
      if (session == null) {
        // users/{uid} 문서가 아직 없음 — 가입 마무리 화면으로
        _pendingGoogleUser = googleUser;
        notifyListeners();
        return null;
      }
      _registerCloudCompany(session.company);
      startSession(_accountFromCloud(session.account));
      return null;
    } on CloudException catch (error) {
      return error.message;
    } catch (error) {
      return friendlyFirestoreError(error);
    }
  }

  /// Google 가입 마무리 — 사업자(관리자).
  /// 새 업체와 고유 업체 코드(SITE-XXXX)를 만들고 users/{uid} 를 쓴 뒤 바로 들어갑니다.
  /// 사업자등록번호는 체크섬(+공공데이터 키가 있으면 국세청 상태)을 통과해야 합니다.
  Future<SignupResult> completeGoogleSignUpAsOwner({
    required String companyName,
    required String name,
    String businessNumber = '',
  }) async {
    final GoogleAuthUser? googleUser = _pendingGoogleUser;
    if (googleUser == null) {
      return const SignupResult.failure(
        'Google 로그인 정보가 없습니다. Google로 계속하기를 다시 눌러 주세요.',
      );
    }
    final String company = companyName.trim();
    if (company.isEmpty) return const SignupResult.failure('회사명을 입력해 주세요.');
    final String ownerName =
        name.trim().isEmpty ? googleUser.suggestedName : name.trim();
    if (ownerName.isEmpty) return const SignupResult.failure('이름을 입력해 주세요.');
    final String? businessError = await verifyBusinessNumber(
      businessNumber,
      registry: _businessRegistry,
    );
    if (businessError != null) return SignupResult.failure(businessError);
    final String businessDigits = businessNumberDigits(businessNumber);

    final CloudBackend? cloud = _cloud;
    if (cloud != null) {
      try {
        final CloudSession session = await cloud.completeGoogleSignUpOwner(
          companyName: company,
          name: ownerName,
          businessNumber: businessDigits,
        );
        final Company model = _registerCloudCompany(session.company);
        final Account account = _accountFromCloud(session.account);
        _pendingGoogleUser = null;
        startSession(account);
        return SignupResult.success(account, model);
      } on CloudException catch (error) {
        return SignupResult.failure(error.message);
      } catch (error) {
        return SignupResult.failure(friendlyFirestoreError(error));
      }
    }

    // ── 인메모리 모드 (Firebase 없이) ──
    final Company created = Company(
      id: _nextId('co'),
      name: company,
      code: _generateCompanyCode(),
      ownerName: ownerName,
      createdAt: DateTime.now(),
      businessNumber: businessDigits,
    );
    companies.add(created);
    _workspaces.putIfAbsent(created.id, () => CompanyWorkspace());
    final Account account = Account(
      id: googleUser.uid,
      loginId: googleUser.email,
      name: ownerName,
      role: UserRole.owner,
      companyId: created.id,
      hasAdminAccess: true,
    );
    accounts.add(account);
    _pendingGoogleUser = null;
    startSession(account);
    return SignupResult.success(account, created);
  }

  /// Google 가입 마무리 — 직원. 업체 코드로 업체를 확인하고 바로 들어갑니다.
  Future<SignupResult> completeGoogleSignUpAsEmployee({
    required String code,
    required String name,
    required String jobTitle,
  }) async {
    final GoogleAuthUser? googleUser = _pendingGoogleUser;
    if (googleUser == null) {
      return const SignupResult.failure(
        'Google 로그인 정보가 없습니다. Google로 계속하기를 다시 눌러 주세요.',
      );
    }
    final String rawCode = code.trim();
    if (rawCode.isEmpty) return const SignupResult.failure('업체 코드를 입력해 주세요.');
    final String employeeName =
        name.trim().isEmpty ? googleUser.suggestedName : name.trim();
    if (employeeName.isEmpty) return const SignupResult.failure('이름을 입력해 주세요.');
    final String title = jobTitle.trim();

    // 데모 업체(TEST-0000)는 메모리에만 있는 시드 데이터입니다.
    final Company? localMatch = companyByCode(rawCode);
    if (localMatch != null && localMatch.id == 'co-demo') {
      return const SignupResult.failure(
        '데모 업체에는 실제 계정으로 가입할 수 없습니다. 사업자에게 실제 코드를 받아 주세요.',
      );
    }

    final CloudBackend? cloud = _cloud;
    if (cloud != null) {
      try {
        final CloudSession session = await cloud.completeGoogleSignUpEmployee(
          code: rawCode,
          name: employeeName,
          jobTitle: title,
        );
        final Company model = _registerCloudCompany(session.company);
        final Account account = _accountFromCloud(session.account);
        _pendingGoogleUser = null;
        startSession(account);
        return SignupResult.success(account, model);
      } on CloudException catch (error) {
        return SignupResult.failure(error.message);
      } catch (error) {
        return SignupResult.failure(friendlyFirestoreError(error));
      }
    }

    // ── 인메모리 모드 (Firebase 없이) ──
    final Company? company = companyByCode(rawCode);
    if (company == null) {
      return const SignupResult.failure(
        '업체 코드를 찾을 수 없습니다. 사업자에게 코드를 확인해 주세요.',
      );
    }
    final Account account = Account(
      id: googleUser.uid,
      loginId: googleUser.email,
      name: employeeName,
      role: UserRole.employee,
      companyId: company.id,
      jobTitle: title,
    );
    accounts.add(account);
    final CompanyWorkspace workspace =
        _workspaces[company.id] ??= CompanyWorkspace();
    if (!workspace.employees.any((Employee e) => e.name == employeeName)) {
      workspace.employees.add(
        Employee(name: employeeName, role: title.isEmpty ? '직원' : title),
      );
    }
    _pendingGoogleUser = null;
    startSession(account);
    return SignupResult.success(account, company);
  }

  /// `Google 가입 마무리` 화면에서 취소 — Firebase 로그인도 정리합니다.
  Future<void> cancelGoogleSignUp() async {
    if (_pendingGoogleUser == null) return;
    _pendingGoogleUser = null;
    notifyListeners();
    final CloudBackend? cloud = _cloud;
    if (cloud != null) {
      try {
        await cloud.signOut();
      } catch (_) {
        // 이미 로그아웃된 경우 등 — 화면 상태는 위에서 정리했습니다.
      }
    }
  }

  /// 가입 직후 등, 계정을 바로 로그인 상태로 만듭니다.
  void startSession(Account account) {
    _currentAccount = account;
    if (account.isDemo) {
      // 데모 체험으로 들어가면 Firebase 로그인은 정리합니다.
      // (새로고침했을 때 실제 계정으로 돌아가지 않도록)
      final CloudBackend? cloud = _cloud;
      if (cloud != null && cloud.currentUid != null) {
        unawaited(cloud.signOut());
      }
    } else {
      _attachCloudCompany(account.companyId);
    }
    notifyListeners();
  }

  /// 로그아웃 — Firestore 실시간 구독을 끊고 Firebase 로그인도 해제합니다.
  Future<void> signOut() async {
    if (_currentAccount == null && _pendingGoogleUser == null) return;
    _cancelCloudSubscriptions();
    _currentAccount = null;
    _pendingGoogleUser = null;
    cloudMessage = null;
    notifyListeners();

    final CloudBackend? cloud = _cloud;
    if (cloud != null) {
      try {
        await cloud.signOut();
      } catch (_) {
        // 이미 로그아웃된 경우 등 — 화면 상태는 위에서 정리했습니다.
      }
    }
  }

  /// 데모 업체(TEST-0000)로 바로 들어가기 — 로그인 화면의 원클릭 체험용
  void startDemoSession({required UserRole role}) {
    for (final Account a in accounts) {
      if (a.isDemo && a.role == role) {
        startSession(a);
        return;
      }
    }
  }

  Account? _accountByLoginId(String loginId) {
    final String needle = loginId.trim().toLowerCase();
    for (final Account a in accounts) {
      if (a.loginId.toLowerCase() == needle) return a;
    }
    return null;
  }

  /// 사업자 가입 — Firebase Auth 계정 → 새 업체와 고유 업체 코드(SITE-XXXX)
  /// → Firestore companies/{companyId} + users/{uid}(role: owner)
  /// (로그인은 가입 완료 화면에서 [관리자 화면 시작하기] 를 누를 때 합니다)
  /// 사업자등록번호는 체크섬(+공공데이터 키가 있으면 국세청 상태)을 통과해야 합니다.
  Future<SignupResult> createCompanyAccount({
    required String companyName,
    required String ownerName,
    required String email,
    required String password,
    String businessNumber = '',
  }) async {
    final String company = companyName.trim();
    final String owner = ownerName.trim();
    final String mail = email.trim();

    if (company.isEmpty) {
      return const SignupResult.failure('회사명을 입력해 주세요.');
    }
    if (owner.isEmpty) {
      return const SignupResult.failure('대표자(관리자) 이름을 입력해 주세요.');
    }
    final String? businessError = await verifyBusinessNumber(
      businessNumber,
      registry: _businessRegistry,
    );
    if (businessError != null) return SignupResult.failure(businessError);
    final String businessDigits = businessNumberDigits(businessNumber);
    final String? emailError = validateEmail(mail);
    if (emailError != null) return SignupResult.failure(emailError);
    final String? passwordError = validatePassword(password);
    if (passwordError != null) return SignupResult.failure(passwordError);

    final CloudBackend? cloud = _cloud;
    if (cloud != null) {
      try {
        final CloudSession session = await cloud.signUpOwner(
          companyName: company,
          ownerName: owner,
          email: mail,
          password: password,
          businessNumber: businessDigits,
        );
        final Company model = _registerCloudCompany(session.company);
        return SignupResult.success(_accountFromCloud(session.account), model);
      } on CloudException catch (error) {
        return SignupResult.failure(error.message);
      } catch (error) {
        return SignupResult.failure(friendlyFirestoreError(error));
      }
    }

    // ── 인메모리 모드 (Firebase 없이) ──
    if (_accountByLoginId(mail) != null) {
      return const SignupResult.failure('이미 사용 중인 이메일입니다. 다른 이메일로 가입해 주세요.');
    }

    final Company created = Company(
      id: _nextId('co'),
      name: company,
      code: _generateCompanyCode(),
      ownerName: owner,
      createdAt: DateTime.now(),
      businessNumber: businessDigits,
    );
    companies.add(created);
    _workspaces[created.id] = CompanyWorkspace();

    final Account account = Account(
      id: _nextId('acct'),
      loginId: mail,
      name: owner,
      role: UserRole.owner,
      companyId: created.id,
    );
    accounts.add(account);
    _localPasswords[mail.toLowerCase()] = password;
    notifyListeners();
    return SignupResult.success(account, created);
  }

  /// 직원 가입 — 입력한 업체 코드로 Firestore companies 를 조회해 업체를 확인하고,
  /// Firebase Auth 계정 → users/{uid}(role: employee, companyId) 를 만듭니다.
  /// 가입 즉시 관리자 화면 [직원 출근] · 프로젝트 인원 배정에 보입니다.
  Future<SignupResult> joinCompany({
    required String code,
    required String name,
    required String email,
    required String password,
    String jobTitle = '',
  }) async {
    final String rawCode = code.trim();
    final String employeeName = name.trim();
    final String mail = email.trim();
    final String title = jobTitle.trim();

    if (rawCode.isEmpty) return const SignupResult.failure('업체 코드를 입력해 주세요.');
    if (employeeName.isEmpty) return const SignupResult.failure('이름을 입력해 주세요.');
    final String? emailError = validateEmail(mail);
    if (emailError != null) return SignupResult.failure(emailError);
    final String? passwordError = validatePassword(password);
    if (passwordError != null) return SignupResult.failure(passwordError);

    // 데모 업체(TEST-0000)는 메모리에만 있는 시드 데이터입니다.
    final Company? localMatch = companyByCode(rawCode);
    if (localMatch != null && localMatch.id == 'co-demo') {
      return const SignupResult.failure(
        '데모 업체에는 실제 계정으로 가입할 수 없습니다. 데모 버튼으로 둘러보거나 사업자에게 실제 코드를 받아 주세요.',
      );
    }

    final CloudBackend? cloud = _cloud;
    if (cloud != null) {
      try {
        final CloudSession session = await cloud.signUpEmployee(
          code: rawCode,
          name: employeeName,
          jobTitle: title,
          email: mail,
          password: password,
        );
        final Company model = _registerCloudCompany(session.company);
        return SignupResult.success(_accountFromCloud(session.account), model);
      } on CloudException catch (error) {
        return SignupResult.failure(error.message);
      } catch (error) {
        return SignupResult.failure(friendlyFirestoreError(error));
      }
    }

    // ── 인메모리 모드 (Firebase 없이) ──
    final Company? company = companyByCode(rawCode);
    if (company == null) {
      return const SignupResult.failure('업체 코드를 찾을 수 없습니다. 사업자에게 코드를 확인해 주세요.');
    }
    if (_accountByLoginId(mail) != null) {
      return const SignupResult.failure('이미 사용 중인 이메일입니다. 다른 이메일로 가입해 주세요.');
    }

    final Account account = Account(
      id: _nextId('acct'),
      loginId: mail,
      name: employeeName,
      role: UserRole.employee,
      companyId: company.id,
      jobTitle: title,
    );
    accounts.add(account);
    _localPasswords[mail.toLowerCase()] = password;

    final CompanyWorkspace workspace =
        _workspaces[company.id] ??= CompanyWorkspace();
    if (!workspace.employees.any((Employee e) => e.name == employeeName)) {
      workspace.employees.add(
        Employee(name: employeeName, role: title.isEmpty ? '직원' : title),
      );
    }
    notifyListeners();
    return SignupResult.success(account, company);
  }

  /// 업체 코드로 업체 찾기 — 직원 가입 화면의 실시간 확인용.
  /// Firebase 를 쓰면 Firestore companies 컬렉션을 조회합니다.
  Future<Company?> lookupCompanyByCode(String code) async {
    final Company? local = companyByCode(code);
    if (local != null) return local;
    final CloudBackend? cloud = _cloud;
    if (cloud == null) return null;
    try {
      final CloudCompany? found = await cloud.findCompanyByCode(code);
      if (found == null) return null;
      return _registerCloudCompany(found);
    } catch (error) {
      debugPrint('업체 코드 조회 실패: $error');
      return null;
    }
  }

  /// 업체 코드 발급 — SITE-XXXX 네 자리 숫자, 중복 없이 만듭니다.
  String _generateCompanyCode() {
    final Random random = Random();
    for (int attempt = 0; attempt < 200; attempt++) {
      final String code = 'SITE-${1000 + random.nextInt(9000)}';
      if (companyByCode(code) == null) return code;
    }
    int number = 1001;
    while (companyByCode('SITE-$number') != null) {
      number++;
    }
    return 'SITE-$number';
  }

  // ── Firebase 연동 보조 ─────────────────────────────────────────────────

  /// Firestore 에서 읽은 업체를 앱 모델로 바꿔 [companies] 에 넣어 둡니다.
  Company _registerCloudCompany(CloudCompany cloudCompany) {
    final Company model = _companyModel(cloudCompany);
    final int index = companies.indexWhere((Company c) => c.id == model.id);
    if (index >= 0) {
      companies[index] = model;
    } else {
      companies.add(model);
    }
    _workspaces.putIfAbsent(model.id, () => CompanyWorkspace());
    return model;
  }

  Company _companyModel(CloudCompany c) => Company(
        id: c.id,
        name: c.name,
        code: c.code,
        ownerName: c.ownerName,
        createdAt: c.createdAt,
        businessNumber: c.businessNumber,
      );

  Account _accountFromCloud(CloudAccount c) => Account(
        id: c.uid,
        loginId: c.email,
        name: c.name,
        role: c.isOwner ? UserRole.owner : UserRole.employee,
        companyId: c.companyId,
        jobTitle: c.jobTitle,
        hasAdminAccess: c.hasAdminAccess,
      );

  String _cloudMessageOf(Object error) {
    if (error is CloudException) return error.message;
    return friendlyFirestoreError(error);
  }

  void _cancelCloudSubscriptions() {
    for (final StreamSubscription<dynamic> sub in _cloudSubscriptions) {
      unawaited(sub.cancel());
    }
    _cloudSubscriptions.clear();
    _liveCompanyId = null;
    _cloudMembers.clear();
    _logPhotoCache.clear();
    _logPhotosLoading.clear();
  }

  /// 업체 자료(직원 · 현장 · 출근 · 일지)를 Firestore 실시간 구독으로 연결합니다.
  void _attachCloudCompany(String companyId) {
    final CloudBackend? cloud = _cloud;
    if (cloud == null || companyId.isEmpty) return;
    if (_liveCompanyId == companyId && _cloudSubscriptions.isNotEmpty) return;
    _cancelCloudSubscriptions();
    _liveCompanyId = companyId;
    _cloudSubscriptions.addAll(
      cloud.listenCompany(
        companyId: companyId,
        onUsers: _applyCloudUsers,
        onProjects: _applyCloudProjects,
        onAttendance: _applyCloudAttendance,
        onDailyLogs: _applyCloudLogs,
        onSelfAccount: _applySelfAccount,
        onError: (Object error) {
          cloudMessage = _cloudMessageOf(error);
          debugPrint('Firestore 구독 오류: $error');
          notifyListeners();
        },
      ),
    );
  }

  /// 직원 명단 — users 컬렉션 중 role: employee (관리자 계정은 제외)
  ///
  /// 관리자 권한을 받은 직원(hasAdminAccess: true)도 role 은 employee 그대로라
  /// 출근 체크 · 프로젝트 인원 배정 명단에 계속 남습니다.
  void _applyCloudUsers(List<Map<String, dynamic>> rows) {
    final List<Employee> list = <Employee>[];
    final List<CompanyMember> members = <CompanyMember>[];
    for (final Map<String, dynamic> row in rows) {
      final String name = (row['name'] as String?) ?? '';
      final bool isOwner = (row['role'] as String?) == 'owner';
      if (name.isNotEmpty) {
        members.add(
          CompanyMember(
            uid: (row['id'] as String?) ?? '',
            name: name,
            email: (row['email'] as String?) ?? '',
            jobTitle: (row['jobTitle'] as String?) ?? '',
            isOwner: isOwner,
            hasAdminAccess: isOwner || row['hasAdminAccess'] == true,
          ),
        );
      }
      if (isOwner) continue;
      if (name.isEmpty) continue;
      final String title = (row['jobTitle'] as String?) ?? '';
      list.add(Employee(name: name, role: title.isEmpty ? '직원' : title));
    }
    list.sort((Employee a, Employee b) => a.name.compareTo(b.name));
    members.sort(_compareMembers);
    _workspace.employees
      ..clear()
      ..addAll(list);
    _cloudMembers
      ..clear()
      ..addAll(members);
    _syncCurrentAccountFromMembers();
    notifyListeners();
  }

  /// 지금 로그인한 사람의 users/{uid} 문서 변화 — 관리자 권한이 바뀌면
  /// 새로고침 · 재로그인 없이 앱 상단의 [직원 모드 / 관리자 모드] 탭이 열립니다.
  void _applySelfAccount(Map<String, dynamic> data) {
    final Account? account = _currentAccount;
    if (account == null) return;
    if ((data['uid'] as String?) != account.id) return;
    final bool hasAdminAccess = account.role.isOwner || data['hasAdminAccess'] == true;
    if (hasAdminAccess == account.hasAdminAccess) return;
    _currentAccount = account.copyWith(hasAdminAccess: hasAdminAccess);
    notifyListeners();
  }

  /// 구독으로 받은 구성원 목록에서 지금 로그인한 계정의 관리자 권한을 맞춥니다.
  void _syncCurrentAccountFromMembers() {
    final Account? account = _currentAccount;
    if (account == null) return;
    for (final CompanyMember member in _cloudMembers) {
      if (member.uid != account.id) continue;
      final bool allowed = account.role.isOwner || member.hasAdminAccess;
      if (allowed != account.hasAdminAccess) {
        _currentAccount = account.copyWith(hasAdminAccess: allowed);
      }
      return;
    }
  }

  static int _compareMembers(CompanyMember a, CompanyMember b) {
    // 사업자를 먼저, 그다음에는 이름 순서로
    if (a.isOwner != b.isOwner) return a.isOwner ? -1 : 1;
    return a.name.compareTo(b.name);
  }

  void _applyCloudProjects(List<Map<String, dynamic>> rows) {
    final List<Project> list = <Project>[];
    for (final Map<String, dynamic> row in rows) {
      final String id = (row['id'] as String?) ?? '';
      if (id.isEmpty) continue;
      final List<dynamic> rawNames =
          (row['assignedEmployeeNames'] as List<dynamic>?) ?? const <dynamic>[];
      list.add(
        Project(
          id: id,
          name: (row['name'] as String?) ?? '현장',
          address: (row['address'] as String?) ?? '주소 미등록',
          client: (row['client'] as String?) ?? '발주처 미등록',
          startDate: cloudDateTime(row['startDate']) ??
              cloudDateTime(row['createdAt']),
          status: (row['status'] as String?) == 'completed'
              ? ProjectStatus.completed
              : ProjectStatus.active,
          assignedEmployeeNames: <String>[
            for (final dynamic name in rawNames)
              if (name is String) name,
          ],
        ),
      );
    }
    // 시작일이 없는 예전 문서는 뒤로 모아 두고, 화면에서는 첫 일지 날짜로 채워 보여 줍니다.
    list.sort((Project a, Project b) => (a.startDate ?? DateTime(2100))
        .compareTo(b.startDate ?? DateTime(2100)));
    _workspace.projects
      ..clear()
      ..addAll(list);
    notifyListeners();
  }

  void _applyCloudAttendance(List<Map<String, dynamic>> rows) {
    final List<AttendanceRecord> list = <AttendanceRecord>[];
    for (final Map<String, dynamic> row in rows) {
      final DateTime? checkIn = cloudDateTime(row['checkIn']);
      if (checkIn == null) continue;
      list.add(
        AttendanceRecord(
          id: (row['id'] as String?) ?? '',
          employeeName: (row['employeeName'] as String?) ?? '',
          checkIn: checkIn,
        ),
      );
    }
    list.sort((AttendanceRecord a, AttendanceRecord b) =>
        a.checkIn.compareTo(b.checkIn));
    _workspace.attendance
      ..clear()
      ..addAll(list);
    notifyListeners();
  }

  void _applyCloudLogs(List<Map<String, dynamic>> rows) {
    final List<SiteLog> list = <SiteLog>[];
    final List<String> needPhotos = <String>[];
    // 같은 id 가 두 번 들어오면(구독 중복 등) 뒤엣것을 건너뛰어 한 줄만 남깁니다.
    final Set<String> seenIds = <String>{};
    for (final Map<String, dynamic> row in rows) {
      final String id = (row['id'] as String?) ?? '';
      if (id.isEmpty) continue;
      if (!seenIds.add(id)) continue;
      final DateTime? date = cloudDateTime(row['date']);
      if (date == null) continue;

      final List<dynamic> rawWorkers =
          (row['workerNames'] as List<dynamic>?) ?? const <dynamic>[];
      final List<dynamic> rawMaterials =
          (row['materials'] as List<dynamic>?) ?? const <dynamic>[];
      final List<dynamic> rawPhotos =
          (row['photos'] as List<dynamic>?) ?? const <dynamic>[];
      final List<String> photoUrls = <String>[
        for (final dynamic url in (row['photoUrls'] as List<dynamic>?) ?? const <dynamic>[])
          if (url is String && url.isNotEmpty) url,
      ];
      // 예전 문서는 photos 배열, 새 문서는 photoLabels + photoCount 로 사진 수를 압니다.
      final List<dynamic> rawLabels =
          (row['photoLabels'] as List<dynamic>?) ?? const <dynamic>[];
      final int photoCount = (row['photoCount'] as num?)?.toInt() ??
          (rawLabels.isNotEmpty ? rawLabels.length : rawPhotos.length);

      List<SitePhoto> photos = sitePhotosFromCloud(
        rawPhotos,
        photoUrls,
        labels: <String>[
          for (final dynamic label in rawLabels)
            if (label is String) label,
        ],
      );
      final List<SitePhoto>? cachedPhotos = _logPhotoCache[id];
      if (cachedPhotos != null) {
        photos = mergeStoredPhotos(photos, cachedPhotos);
      } else if (photoCount > 0) {
        needPhotos.add(id);
      }

      list.add(
        SiteLog(
          id: id,
          projectId: (row['projectId'] as String?) ?? '',
          date: date,
          author: (row['author'] as String?) ?? '',
          workerCount: (row['workerCount'] as num?)?.toInt() ?? 0,
          workerNames: <String>[
            for (final dynamic name in rawWorkers)
              if (name is String) name,
          ],
          materials: <MaterialUsage>[
            for (final dynamic item in rawMaterials)
              if (item is Map)
                MaterialUsage(
                  name: (item['name'] as String?) ?? '',
                  quantity: (item['quantity'] as num?)?.toDouble() ?? 0,
                  unit: (item['unit'] as String?) ?? '',
                ),
          ],
          photos: photos,
          memo: (row['memo'] as String?) ?? '',
          createdAt: cloudDateTime(row['createdAt']) ?? date,
        ),
      );
    }
    _workspace.logs
      ..clear()
      ..addAll(list);
    notifyListeners();

    final String? companyId = _currentAccount?.companyId;
    if (companyId != null && companyId.isNotEmpty && needPhotos.isNotEmpty) {
      unawaited(_loadLogPhotos(companyId, needPhotos));
    }
  }

  /// 일지들의 사진 서브컬렉션(`daily_logs/{logId}/photos`)을 읽어 캐싱하고
  /// 화면에 다시 그립니다. (한 번 읽은 일지는 다시 요청하지 않습니다)
  Future<void> _loadLogPhotos(String companyId, List<String> logIds) async {
    final CloudBackend? cloud = _cloud;
    if (cloud == null) return;
    for (final String logId in logIds) {
      if (_logPhotoCache.containsKey(logId)) continue;
      if (!_logPhotosLoading.add(logId)) continue;
      try {
        final List<CloudLogPhoto> stored = await cloud.loadLogPhotos(
          companyId: companyId,
          logId: logId,
        );
        if (_currentAccount?.companyId != companyId) return;
        _logPhotoCache[logId] = <SitePhoto>[
          for (final CloudLogPhoto photo in stored)
            SitePhoto.fromCloudPhoto(photo),
        ];
        _applyCachedLogPhotos();
      } catch (error) {
        cloudMessage = _cloudMessageOf(error);
        debugPrint('일지 사진 읽기 실패: $error');
        notifyListeners();
      } finally {
        _logPhotosLoading.remove(logId);
      }
    }
  }

  /// 캐싱된 사진을 지금 화면의 일지에 합칩니다.
  void _applyCachedLogPhotos() {
    bool changed = false;
    for (int i = 0; i < _workspace.logs.length; i++) {
      final SiteLog log = _workspace.logs[i];
      final List<SitePhoto>? stored = _logPhotoCache[log.id];
      if (stored == null) continue;
      _workspace.logs[i] = log.withPhotos(mergeStoredPhotos(log.photos, stored));
      changed = true;
    }
    if (changed) notifyListeners();
  }

  // ── Firestore 쓰기 (실시간 구독이 화면을 다시 맞춰 줍니다) ───────────────

  /// 새 기록 id — Firestore 를 쓰는 계정에서는 실행마다 겹치지 않는 id 를 씁니다.
  String _newId(String prefix) => isCloudSession
      ? '$prefix-${DateTime.now().microsecondsSinceEpoch}'
      : _nextId(prefix);

  void _pushProject(Project project) {
    if (!isCloudSession) return;
    final String companyId = _currentAccount!.companyId;
    _cloud!
        .saveProject(
      companyId: companyId,
      projectId: project.id,
      data: <String, dynamic>{
        'name': project.name,
        'address': project.address,
        'client': project.client,
        // 시작일을 모르는 예전 문서는 null 을 덮어쓰지 않도록 건너뜁니다.
        if (project.startDate != null) 'startDate': project.startDate,
        'status': project.isActive ? 'active' : 'completed',
        'assignedEmployeeNames': project.assignedEmployeeNames,
      },
    )
        .catchError(_noteCloudError);
  }

  void _pushAttendance(AttendanceRecord record) {
    if (!isCloudSession) return;
    final String companyId = _currentAccount!.companyId;
    _cloud!
        .saveAttendance(
      companyId: companyId,
      recordId: record.id,
      employeeName: record.employeeName,
      checkIn: record.checkIn,
    )
        .catchError(_noteCloudError);
  }

  void _removeAttendance(String recordId) {
    if (!isCloudSession) return;
    final String companyId = _currentAccount!.companyId;
    _cloud!
        .deleteAttendance(companyId: companyId, recordId: recordId)
        .catchError(_noteCloudError);
  }

  void _pushSiteLog(SiteLog log) {
    if (!isCloudSession) return;
    final String companyId = _currentAccount!.companyId;
    _cloud!
        .saveDailyLog(
      companyId: companyId,
      logId: log.id,
      data: siteLogDocumentData(log),
    )
        .catchError(_noteCloudError);
  }

  /// Firestore 쓰기 실패 — 화면에 안내할 문구를 남겨 둡니다.
  void _noteCloudError(Object error) {
    cloudMessage = _cloudMessageOf(error);
    debugPrint('Firestore 쓰기 실패: $error');
    notifyListeners();
  }

  /// 지금 로그인한 업체의 데이터 공간. (로그인 전에는 빈 임시 공간)
  CompanyWorkspace get _workspace {
    final Account? account = _currentAccount;
    if (account == null) return _scratchWorkspace ??= CompanyWorkspace();
    return _workspaces[account.companyId] ??= CompanyWorkspace();
  }

  // ── 데이터 (지금 로그인한 업체 기준) ────────────────────────────────────────

  List<Project> get projects => _workspace.projects;
  List<SiteLog> get logs => _workspace.logs;
  List<AttendanceRecord> get attendance => _workspace.attendance;
  List<Employee> get employees => _workspace.employees;

  // ── 구성원 · 직원 관리자 권한 설정 ──────────────────────────────────────────

  /// 우리 업체 구성원 목록 — '직원 관리자 권한 설정' 화면이 씁니다.
  ///
  /// Firestore 로 로그인한 실행에서는 users 컬렉션 실시간 구독 결과를 쓰고,
  /// 데모 · 인메모리 모드에서는 메모리에 있는 계정과 직원 명단으로 만듭니다.
  List<CompanyMember> get companyMembers {
    if (isCloudSession) {
      return List<CompanyMember>.unmodifiable(_cloudMembers);
    }
    return List<CompanyMember>.unmodifiable(_localMembers());
  }

  /// 권한 설정 화면에 보여 줄 직원 (사업자 자신은 제외)
  List<CompanyMember> get employeesForPermission => companyMembers
      .where((CompanyMember m) => !m.isOwner)
      .toList(growable: false);

  /// 인메모리 모드의 구성원 목록 — 계정이 있는 사람은 계정 정보로,
  /// 명단에만 있는 직원(데모 업체의 다른 직원 등)은 이름으로 한 줄을 만듭니다.
  List<CompanyMember> _localMembers() {
    final Account? me = _currentAccount;
    if (me == null) return const <CompanyMember>[];
    final List<CompanyMember> members = <CompanyMember>[];
    final Set<String> seen = <String>{};
    for (final Account a in accounts) {
      if (a.companyId != me.companyId) continue;
      seen.add(a.name);
      members.add(
        CompanyMember(
          uid: a.id,
          name: a.name,
          email: a.loginId,
          jobTitle: a.jobTitle,
          isOwner: a.role.isOwner,
          hasAdminAccess: a.role.isOwner || a.hasAdminAccess,
        ),
      );
    }
    for (final Employee e in _workspace.employees) {
      if (seen.contains(e.name)) continue;
      final String uid = 'local:${e.name}';
      members.add(
        CompanyMember(
          uid: uid,
          name: e.name,
          email: '',
          jobTitle: e.role == '직원' ? '' : e.role,
          isOwner: false,
          hasAdminAccess: _localAdminAccess[uid] ?? false,
        ),
      );
    }
    members.sort(_compareMembers);
    return members;
  }

  /// 직원의 관리자 권한을 켜고 끕니다.
  ///
  /// · Firestore 로그인: users/{uid}.hasAdminAccess 를 바로 저장합니다.
  /// · 데모 · 인메모리: 메모리의 계정 값만 바꿉니다.
  /// · role 은 employee 그대로라 그 직원은 직원 명단에 계속 남습니다.
  /// 실패하면 바꾸기 전 값으로 되돌리고 화면에 보여 줄 안내 문구를 돌려줍니다.
  Future<String?> setMemberAdminAccess(
    String uid, {
    required bool hasAdminAccess,
  }) async {
    final CompanyMember? before = _memberByUid(uid);
    if (before == null) return '변경할 직원을 찾지 못했습니다.';
    if (before.isOwner) return '사업자 계정의 권한은 바꿀 수 없습니다.';

    _applyAdminAccessLocally(uid, hasAdminAccess);
    notifyListeners();

    if (!isCloudSession) return null;

    try {
      await _cloud!.setAdminAccess(uid: uid, hasAdminAccess: hasAdminAccess);
      return null;
    } catch (error) {
      // 저장하지 못했으면 화면을 원래 상태로 되돌립니다.
      _applyAdminAccessLocally(uid, !hasAdminAccess);
      cloudMessage = _cloudMessageOf(error);
      notifyListeners();
      return cloudMessage;
    }
  }

  CompanyMember? _memberByUid(String uid) {
    for (final CompanyMember m in companyMembers) {
      if (m.uid == uid) return m;
    }
    return null;
  }

  void _applyAdminAccessLocally(String uid, bool hasAdminAccess) {
    // 인메모리 구독 목록이 남아 있으면 그 줄도 함께 맞춥니다.
    final int index = _cloudMembers.indexWhere((CompanyMember m) => m.uid == uid);
    if (index >= 0) {
      final CompanyMember m = _cloudMembers[index];
      _cloudMembers[index] = CompanyMember(
        uid: m.uid,
        name: m.name,
        email: m.email,
        jobTitle: m.jobTitle,
        isOwner: m.isOwner,
        hasAdminAccess: hasAdminAccess,
      );
    }

    // 계정이 있는 직원이면 그 계정 값을 바꿉니다. (지금 로그인한 사람 포함)
    for (int i = 0; i < accounts.length; i++) {
      if (accounts[i].id != uid) continue;
      if (accounts[i].role.isOwner) return;
      accounts[i] = accounts[i].copyWith(hasAdminAccess: hasAdminAccess);
      if (_currentAccount?.id == uid) {
        _currentAccount = accounts[i];
      }
      return;
    }

    // 계정 없이 명단에만 있는 직원 (데모 업체 등)
    _localAdminAccess[uid] = hasAdminAccess;
  }

  // ── 조회 ────────────────────────────────────────────────────────────────────

  List<Project> get activeProjects =>
      projects.where((Project p) => p.isActive).toList();

  Project? projectById(String id) {
    for (final Project p in projects) {
      if (p.id == id) return p;
    }
    return null;
  }

  /// 오늘 이 직원의 출근 기록 (없으면 null)
  AttendanceRecord? todayRecordFor(String employee) {
    final DateTime now = DateTime.now();
    for (final AttendanceRecord r in attendance) {
      if (r.employeeName == employee && isSameDay(r.checkIn, now)) {
        return r;
      }
    }
    return null;
  }

  /// 오늘 출근을 등록한 직원인지 (직원 선택 칩의 '출근' 배지)
  bool checkedInToday(String employee) => todayRecordFor(employee) != null;

  /// 특정 날짜의 이 직원 출근 기록 (달력에서 날짜별로 조회할 때 사용)
  AttendanceRecord? recordForDay(String employee, DateTime day) {
    AttendanceRecord? found;
    for (final AttendanceRecord r in attendance) {
      if (r.employeeName == employee && isSameDay(r.checkIn, day)) {
        found = r;
      }
    }
    return found;
  }

  /// 그 달에 출근 기록이 있는 날짜 수 (달력 요약용 · 직원별 월별 출근일수)
  int workedDayCountInMonth(String employee, DateTime month) {
    return attendance
        .where((AttendanceRecord r) =>
            r.employeeName == employee && isSameMonth(r.checkIn, month))
        .map((AttendanceRecord r) => dayOf(r.checkIn))
        .toSet()
        .length;
  }

  /// 그 달 이 직원이 출근한 날짜 목록 (오래된 날짜부터)
  /// — 관리자 [직원 출근] 리스트에서 직원을 눌렀을 때 보여 주는 상세 목록입니다.
  List<DateTime> workedDaysInMonth(String employee, DateTime month) {
    final Set<DateTime> days = attendance
        .where((AttendanceRecord r) =>
            r.employeeName == employee && isSameMonth(r.checkIn, month))
        .map((AttendanceRecord r) => dayOf(r.checkIn))
        .toSet();
    return days.toList()..sort((DateTime a, DateTime b) => a.compareTo(b));
  }

  /// 그 달 마지막 출근 날짜 (없으면 null) — 리스트의 '최근 출근' 표시용
  DateTime? lastWorkedDayInMonth(String employee, DateTime month) {
    final List<DateTime> days = workedDaysInMonth(employee, month);
    return days.isEmpty ? null : days.last;
  }

  /// 그 달 출근일수 리스트에 올릴 직원 이름 — 회사 직원 명단 + 그 달 기록이 있는 이름.
  /// (명단에서 빠진 사람의 기록도 리스트에서 사라지지 않게 합니다)
  List<String> employeeNamesForMonth(DateTime month) {
    final Set<String> names = <String>{
      for (final Employee e in employees) e.name,
      for (final AttendanceRecord r in attendance)
        if (isSameMonth(r.checkIn, month)) r.employeeName,
    };
    return names.toList();
  }

  /// 직원 직책(역할) — 명단에 없으면 '직원'
  String roleOf(String employee) {
    for (final Employee e in employees) {
      if (e.name == employee) return e.role;
    }
    return '직원';
  }

  int logCountForProject(String projectId) =>
      logs.where((SiteLog l) => l.projectId == projectId).length;

  /// 오늘(작업 날짜 기준) 이 프로젝트에 등록된 일지 수 — 현장 목록 카드용
  int todayLogCountForProject(String projectId) {
    final DateTime now = DateTime.now();
    return logs
        .where((SiteLog l) => l.projectId == projectId && isSameDay(l.date, now))
        .length;
  }

  /// 프로젝트의 총 투입인원(연인원) — 일지에 기록된 날짜별 인원의 합.
  ///
  /// 대시보드 프로젝트 카드의 `총 N명`·상단 `총 투입인원`·프로젝트 상세 지표가
  /// 모두 이 값을 써서, 날짜 줄에 보이는 인원수의 합과 정확히 같습니다.
  int totalWorkersForProject(String projectId) =>
      totalWorkerCountOfDays(dailyWorkforceForProject(projectId));

  /// 프로젝트의 시작일 — 저장된 시작일이 없으면 이 현장의 첫 일지 날짜.
  ///
  /// 시작일이 없던 예전 문서는 화면에서만 첫 일지 날짜(일지도 없으면 오늘)로
  /// 채워 보여 주고, 상세 시트에서 시작일을 고치면 그 날짜가 저장됩니다.
  DateTime startDateOf(Project project) {
    final DateTime? stored = project.startDate;
    if (stored != null) return dayOf(stored);

    DateTime? first;
    for (final SiteLog l in logs) {
      if (l.projectId != project.id) continue;
      final DateTime day = dayOf(l.date);
      if (first == null || day.isBefore(first)) first = day;
    }
    return first ?? dayOf(DateTime.now());
  }

  /// 프로젝트의 일자별 투입 인원 — 현장 일지를 날짜별로 묶어 만듭니다.
  ///
  /// - 일지의 작성자와 투입 인원(workerNames)을 그 날짜의 인원으로 봅니다.
  /// - 아직 일지가 없는 오늘은 프로젝트 배정 인원으로 한 줄을 만듭니다.
  ///   (인원을 배정하면 상세 시트의 일자별 인원에도 바로 보입니다)
  /// - 최근 날짜가 먼저 오도록 정렬합니다.
  List<DailyWorkforce> dailyWorkforceForProject(String projectId) {
    final DateTime today = dayOf(DateTime.now());
    final Project? project = projectById(projectId);
    final List<String> assigned =
        project?.assignedEmployeeNames ?? const <String>[];

    final Map<DateTime, List<SiteLog>> byDay = <DateTime, List<SiteLog>>{};
    for (final SiteLog l in logs) {
      if (l.projectId != projectId) continue;
      byDay.putIfAbsent(dayOf(l.date), () => <SiteLog>[]).add(l);
    }

    final Set<DateTime> days = <DateTime>{...byDay.keys};
    if (project != null && project.isActive && assigned.isNotEmpty) {
      days.add(today);
    }

    final List<DateTime> sorted = days.toList()
      ..sort((DateTime a, DateTime b) => b.compareTo(a));

    return <DailyWorkforce>[
      for (final DateTime day in sorted)
        _workforceOfDay(day, byDay[day] ?? const <SiteLog>[], assigned),
    ];
  }

  /// 하루치 투입 인원 — 배정 인원(오늘) · 일지 작성자 · 일지 인원을 합칩니다.
  DailyWorkforce _workforceOfDay(
    DateTime day,
    List<SiteLog> dayLogs,
    List<String> assigned,
  ) {
    final bool isToday = isSameDay(day, dayOf(DateTime.now()));
    final Set<String> names = <String>{};
    if (isToday) names.addAll(assigned);

    int reported = 0;
    for (final SiteLog l in dayLogs) {
      names.add(l.author);
      names.addAll(l.workerNames);
      if (l.workerCount > reported) reported = l.workerCount;
    }

    return DailyWorkforce(
      day: day,
      names: names.toList(),
      logCount: dayLogs.length,
      reportedWorkerCount: reported,
      hasLog: dayLogs.isNotEmpty,
    );
  }

  /// 대시보드 KPI — 오늘 출근 인원 (사람 기준, 중복 제거)
  int get todayCheckInCount {
    final DateTime now = DateTime.now();
    return attendance
        .where((AttendanceRecord r) => isSameDay(r.checkIn, now))
        .map((AttendanceRecord r) => r.employeeName)
        .toSet()
        .length;
  }

  /// 대시보드 KPI — 진행 중 프로젝트 수
  int get activeProjectCount => activeProjects.length;

  /// 대시보드 KPI — 오늘 등록된 일지 수 (작업 날짜 기준)
  int get todayLogCount {
    final DateTime now = DateTime.now();
    return logs.where((SiteLog l) => isSameDay(l.date, now)).length;
  }

  // ── 변경 동작 ───────────────────────────────────────────────────────────────

  /// 출근 등록 — 날짜를 지정하면 그 날짜의 출근으로 기록합니다.
  /// 오늘은 현재 시각, 과거 날짜는 [kDefaultCheckInOffset](09:00)으로 채웁니다.
  /// 이미 기록이 있거나 아직 오지 않은 날짜면 아무것도 하지 않고 false 를 돌려줍니다.
  bool checkIn({String? employee, DateTime? day}) {
    final String who = employee ?? currentUserName;
    final DateTime today = dayOf(DateTime.now());
    final DateTime target = dayOf(day ?? today);
    if (target.isAfter(today)) return false;
    if (recordForDay(who, target) != null) return false;

    final AttendanceRecord record = AttendanceRecord(
      id: _newId('att'),
      employeeName: who,
      checkIn: isSameDay(target, today)
          ? DateTime.now()
          : target.add(kDefaultCheckInOffset),
    );
    attendance.add(record);
    _pushAttendance(record);
    notifyListeners();
    return true;
  }

  /// 출근 취소 — 그 날짜의 출근 기록을 지워 '미출근'으로 되돌립니다.
  /// 달력 점 · 이 달 근무일 · 오늘 출근 인원 KPI 가 함께 바뀝니다.
  /// 지울 기록이 없으면 아무것도 하지 않고 false 를 돌려줍니다.
  bool cancelCheckIn({String? employee, DateTime? day}) {
    final String who = employee ?? currentUserName;
    final DateTime target = dayOf(day ?? DateTime.now());
    final List<AttendanceRecord> removed = attendance
        .where((AttendanceRecord r) =>
            r.employeeName == who && isSameDay(r.checkIn, target))
        .toList();
    if (removed.isEmpty) return false;
    attendance.removeWhere((AttendanceRecord r) =>
        r.employeeName == who && isSameDay(r.checkIn, target));
    for (final AttendanceRecord record in removed) {
      _removeAttendance(record.id);
    }
    notifyListeners();
    return true;
  }

  /// 현장 일지 저장 — 저장 즉시 관리자 대시보드에도 반영됩니다.
  SiteLog addSiteLog({
    required String projectId,
    required DateTime date,
    required int workerCount,
    required List<String> workerNames,
    required List<MaterialUsage> materials,
    required List<SitePhoto> photos,
    required String memo,
    String? author,
  }) {
    final SiteLog log = SiteLog(
      id: _newId('log'),
      projectId: projectId,
      date: date,
      author: author ?? currentUserName,
      workerCount: workerCount,
      workerNames: List<String>.unmodifiable(workerNames),
      materials: List<MaterialUsage>.unmodifiable(materials),
      photos: List<SitePhoto>.unmodifiable(photos),
      memo: memo,
      createdAt: DateTime.now(),
    );
    upsertSiteLog(logs, log);
    _pushSiteLog(log);
    notifyListeners();
    return log;
  }

  /// 현장 일지 저장 — 첨부한 사진을 Firestore 사진 문서로 먼저 저장한 뒤 일지 저장.
  ///
  /// · 클라우드 로그인 계정: 압축된 사진(JPEG · 약 250KB 이하)을
  ///   `companies/{companyId}/daily_logs/{logId}/photos/{photoId}` 에 사진 1장당
  ///   문서 1개로 저장하고, 일지 문서에는 photoCount · photoLabels 같은
  ///   메타데이터만 씁니다.
  /// · 데모 체험(로그인 안 된 메모리 모드): Firebase 에 쓰지 않고 바이트만 들고 있습니다.
  ///
  /// 사진 저장이 실패하면 [CloudException] 을 그대로 던져 화면이 한국어 안내를 보여 줍니다.
  /// (이때는 일지를 저장하지 않습니다)
  Future<SiteLog> addSiteLogWithPhotoUpload({
    required String projectId,
    required DateTime date,
    required int workerCount,
    required List<String> workerNames,
    required List<MaterialUsage> materials,
    required List<SitePhoto> photos,
    required String memo,
    String? author,
    void Function(double fraction)? onUploadProgress,
  }) async {
    final String logId = _newId('log');
    final List<SitePhoto> resolvedPhotos = List<SitePhoto>.from(photos);

    final SiteLog log = SiteLog(
      id: logId,
      projectId: projectId,
      date: date,
      author: author ?? currentUserName,
      workerCount: workerCount,
      workerNames: List<String>.unmodifiable(workerNames),
      materials: List<MaterialUsage>.unmodifiable(materials),
      photos: List<SitePhoto>.unmodifiable(resolvedPhotos),
      memo: memo,
      createdAt: DateTime.now(),
    );

    if (isCloudSession) {
      final String companyId = _currentAccount!.companyId;
      final List<CloudPhotoUpload> uploads = <CloudPhotoUpload>[
        for (int i = 0; i < resolvedPhotos.length; i++)
          if (resolvedPhotos[i].bytes != null)
            CloudPhotoUpload(
              id: resolvedPhotos[i].id,
              label: resolvedPhotos[i].caption,
              order: i,
              bytes: resolvedPhotos[i].bytes!,
            ),
      ];
      if (uploads.isNotEmpty) {
        await _cloud!.saveDailyLogWithPhotos(
          companyId: companyId,
          logId: logId,
          data: siteLogDocumentData(log),
          photos: uploads,
          onProgress: (int uploadedCount, double currentFileFraction) {
            if (onUploadProgress == null) return;
            final double total = uploads.length.toDouble();
            final double fraction =
                (uploadedCount + currentFileFraction) / total;
            onUploadProgress(fraction.clamp(0, 1).toDouble());
          },
        );
      } else {
        // 사진이 없거나 예전 Storage 주소만 있는 일지는 메타데이터만 저장합니다.
        try {
          await _cloud!.saveDailyLog(
            companyId: companyId,
            logId: logId,
            data: siteLogDocumentData(log),
          );
        } catch (error) {
          throw CloudException(
            'daily-log-save-failed',
            friendlyFirestoreError(error),
          );
        }
      }
      // 방금 저장한 사진은 메모리에 이미 있으니 캐시에도 넣어 두어
      // 피드로 돌아갔을 때 바로 뜨게 합니다.
      _logPhotoCache[logId] = List<SitePhoto>.from(resolvedPhotos);
    }

    // 실시간 구독이 이미 같은 일지를 넣어 두었어도 한 줄만 남도록 id 로 맞춥니다.
    // (예전에는 logs.add 라서 저장할 때마다 목록에 두 줄로 보였습니다)
    upsertSiteLog(logs, log);
    notifyListeners();
    return log;
  }

  /// 현장 일지 수정 — 기존 일지의 id · 작성자 · 작성 시각은 그대로 두고
  /// 날짜 · 투입 인원 · 자재 · 사진 · 작업 내용을 새 값으로 바꿉니다.
  ///
  /// · Firestore: 새로 첨부한 사진만 `daily_logs/{logId}/photos/{photoId}` 에 올리고,
  ///   화면에서 뺀 사진의 사진 문서는 지웁니다. (일지 문서는 메타데이터만 덮어씀)
  /// · 사진 업로드가 실패하면 원래 일지는 그대로 두고 [CloudException] 을 던집니다.
  /// · 로컬 목록은 [upsertSiteLog] 로 같은 id 자리를 바꾸므로 건수는 늘지 않습니다.
  Future<SiteLog> updateSiteLogWithPhotoUpload({
    required SiteLog existing,
    required DateTime date,
    required int workerCount,
    required List<String> workerNames,
    required List<MaterialUsage> materials,
    required List<SitePhoto> photos,
    required String memo,
    void Function(double fraction)? onUploadProgress,
  }) async {
    final String logId = existing.id;
    final List<SitePhoto> resolvedPhotos = List<SitePhoto>.from(photos);
    final SiteLog updated = SiteLog(
      id: logId,
      projectId: existing.projectId,
      date: date,
      // 작성자 · 작성 시각은 처음 쓴 사람과 시각을 그대로 남깁니다.
      author: existing.author,
      workerCount: workerCount,
      workerNames: List<String>.unmodifiable(workerNames),
      materials: List<MaterialUsage>.unmodifiable(materials),
      photos: List<SitePhoto>.unmodifiable(resolvedPhotos),
      memo: memo,
      createdAt: existing.createdAt,
    );

    if (isCloudSession) {
      final String companyId = _currentAccount!.companyId;
      final Set<String> keptIds = <String>{
        for (final SitePhoto photo in resolvedPhotos) photo.id,
      };
      final Set<String> previousIds = <String>{
        for (final SitePhoto photo in existing.photos) photo.id,
      };

      // 수정 화면에서 새로 고른 사진(기존 사진 id 가 아닌 것)만 업로드합니다.
      final List<CloudPhotoUpload> uploads = <CloudPhotoUpload>[
        for (int i = 0; i < resolvedPhotos.length; i++)
          if (resolvedPhotos[i].bytes != null &&
              !previousIds.contains(resolvedPhotos[i].id))
            CloudPhotoUpload(
              id: resolvedPhotos[i].id,
              label: resolvedPhotos[i].caption,
              order: i,
              bytes: resolvedPhotos[i].bytes!,
            ),
      ];

      if (uploads.isNotEmpty) {
        await _cloud!.saveDailyLogWithPhotos(
          companyId: companyId,
          logId: logId,
          data: siteLogDocumentData(updated),
          photos: uploads,
          onProgress: (int uploadedCount, double currentFileFraction) {
            if (onUploadProgress == null) return;
            final double total = uploads.length.toDouble();
            final double fraction =
                (uploadedCount + currentFileFraction) / total;
            onUploadProgress(fraction.clamp(0, 1).toDouble());
          },
        );
      } else {
        try {
          await _cloud!.saveDailyLog(
            companyId: companyId,
            logId: logId,
            data: siteLogDocumentData(updated),
          );
        } catch (error) {
          throw CloudException(
            'daily-log-save-failed',
            friendlyFirestoreError(error),
          );
        }
      }

      // 화면에서 뺀 사진의 문서는 일지 저장이 끝난 뒤에 지웁니다.
      // (먼저 지우면 일지 저장이 실패했을 때 사진만 잃을 수 있습니다)
      final List<String> removedIds =
          previousIds.difference(keptIds).toList(growable: false);
      if (removedIds.isNotEmpty) {
        try {
          await _cloud.deleteLogPhotosByIds(
            companyId: companyId,
            logId: logId,
            photoIds: removedIds,
          );
        } catch (error) {
          // 사진 문서 정리가 실패해도 일지 수정 자체는 이미 저장됐습니다.
          debugPrint('일지 사진 정리 실패: $error');
        }
      }

      _logPhotoCache[logId] = List<SitePhoto>.from(resolvedPhotos);
    }

    upsertSiteLog(logs, updated);
    notifyListeners();
    return updated;
  }

  /// 현장 일지 삭제 — Firestore 일지 문서와 그 아래 사진(`photos`) 문서를 지웁니다.
  ///
  /// 실수로 지우지 않도록 화면에서 확인 대화상자를 거친 뒤 호출합니다.
  /// 삭제가 끝나면 목록에서 빼고 알립니다 — 현장 카드의 `일지 N건`, 대시보드
  /// 합계(총 투입인원 · 작업 일수 · 자재 · 사진)도 같은 목록에서 계산되므로 함께 줄어듭니다.
  Future<void> deleteSiteLog(String logId) async {
    final int index = logs.indexWhere((SiteLog log) => log.id == logId);
    if (index < 0) return;

    if (isCloudSession) {
      final String companyId = _currentAccount!.companyId;
      try {
        await _cloud!.deleteDailyLog(companyId: companyId, logId: logId);
      } catch (error) {
        if (error is CloudException) rethrow;
        throw CloudException(
          'daily-log-delete-failed',
          friendlyFirestoreError(error),
        );
      }
    }

    logs.removeWhere((SiteLog log) => log.id == logId);
    _logPhotoCache.remove(logId);
    notifyListeners();
  }

  /// 새 프로젝트 추가
  Project addProject({
    required String name,
    required String address,
    required String client,
    DateTime? startDate,
  }) {
    final Project project = Project(
      id: _newId('p'),
      name: name,
      address: address,
      client: client,
      startDate: dayOf(startDate ?? DateTime.now()),
      status: ProjectStatus.active,
    );
    projects.add(project);
    _pushProject(project);
    notifyListeners();
    return project;
  }

  /// 프로젝트 시작일 변경 — 목록 카드 배지 · 상세 시트 상단에 바로 반영됩니다.
  void updateProjectStartDate(String projectId, DateTime startDate) {
    final int index = projects.indexWhere((Project p) => p.id == projectId);
    if (index == -1) return;
    projects[index] = projects[index].copyWith(startDate: dayOf(startDate));
    _pushProject(projects[index]);
    notifyListeners();
  }

  /// 진행중 ↔ 완료 상태 전환
  void toggleProjectStatus(String projectId) {
    final int index = projects.indexWhere((Project p) => p.id == projectId);
    if (index == -1) return;
    final Project current = projects[index];
    projects[index] = current.copyWith(
      status: current.isActive ? ProjectStatus.completed : ProjectStatus.active,
    );
    _pushProject(projects[index]);
    notifyListeners();
  }

  /// 프로젝트 배정 인원에 직원을 넣거나 뺍니다.
  void toggleProjectMember(String projectId, String employeeName) {
    final int index = projects.indexWhere((Project p) => p.id == projectId);
    if (index == -1) return;
    final Project current = projects[index];
    final List<String> names = List<String>.of(current.assignedEmployeeNames);
    if (names.contains(employeeName)) {
      names.remove(employeeName);
    } else {
      names.add(employeeName);
    }
    projects[index] = current.copyWith(
      assignedEmployeeNames: List<String>.unmodifiable(names),
    );
    _pushProject(projects[index]);
    notifyListeners();
  }

  /// 새 사진 id 발급 (샘플 사진용)
  String nextPhotoId() => _nextId('photo');

  // ── 더미데이터 ──────────────────────────────────────────────────────────────

  void _seedDemoCompany() {
    // 데모 업체 1곳 + 데모 계정 2개 (관리자 김대표 / 직원 김민수)
    final Company demoCompany = Company(
      id: 'co-demo',
      name: '테스트기업',
      code: demoCompanyCode,
      ownerName: demoOwnerName,
      createdAt: DateTime(2026, 10, 1),
    );
    companies.add(demoCompany);

    final CompanyWorkspace workspace = CompanyWorkspace();
    _workspaces[demoCompany.id] = workspace;

    accounts.addAll(<Account>[
      Account(
        id: 'acct-demo-owner',
        loginId: demoOwnerLoginId,
        name: demoOwnerName,
        role: UserRole.owner,
        companyId: demoCompany.id,
        isDemo: true,
      ),
      Account(
        id: 'acct-demo-employee',
        loginId: demoEmployeeLoginId,
        name: demoEmployeeName,
        role: UserRole.employee,
        companyId: demoCompany.id,
        jobTitle: '철근 · 콘크리트',
        isDemo: true,
      ),
    ]);

    final DateTime now = DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);

    workspace.projects.addAll(<Project>[
      Project(
        id: 'p1',
        name: '하남 A-2 물류센터 신축',
        address: '경기 하남시 망월동 1123',
        client: '대한건설(주)',
        startDate: DateTime(2026, 9, 1),
        assignedEmployeeNames: const <String>['김민수', '이수진', '최영호'],
      ),
      Project(
        id: 'p2',
        name: '성남 판교 근생 신축',
        address: '경기 성남시 판교동 21',
        client: '테스트기업',
        startDate: DateTime(2026, 10, 12),
        assignedEmployeeNames: const <String>['박지훈'],
      ),
      Project(
        id: 'p3',
        name: '서울 서초 오피스 리모델링',
        address: '서울 서초구 서초대로 100',
        client: '서초개발',
        startDate: DateTime(2026, 7, 3),
        status: ProjectStatus.completed,
      ),
      Project(
        id: 'p4',
        name: '수원 영통 창고 보수',
        address: '경기 수원시 영통구 매탄동 55',
        client: '개인 발주',
        startDate: DateTime(2026, 6, 20),
        status: ProjectStatus.completed,
      ),
    ]);

    workspace.employees.addAll(const <Employee>[
      Employee(name: '김민수', role: '철근 · 콘크리트'),
      Employee(name: '박지훈', role: '형틀 목공'),
      Employee(name: '이수진', role: '안전관리'),
      Employee(name: '최영호', role: '전기 · 설비'),
    ]);

    // 오늘: 나(김민수)는 아직 출근 전, 나머지 3명은 출근한 상태
    workspace.attendance.addAll(<AttendanceRecord>[
      AttendanceRecord(
        id: 'att-1',
        employeeName: '박지훈',
        checkIn: today.add(const Duration(hours: 7, minutes: 58)),
      ),
      AttendanceRecord(
        id: 'att-2',
        employeeName: '이수진',
        checkIn: today.add(const Duration(hours: 8, minutes: 5)),
      ),
      AttendanceRecord(
        id: 'att-3',
        employeeName: '최영호',
        checkIn: today.add(const Duration(hours: 8, minutes: 40)),
      ),
    ]);

    // 나(김민수)의 지난달 · 이번 달 출근 기록 — 월간 달력이 여러 날짜로 채워지도록
    _seedAttendanceHistory(workspace, today);

    workspace.logs.addAll(<SiteLog>[
      // 오늘 일지 2건
      SiteLog(
        id: 'log-1',
        projectId: 'p1',
        date: today,
        author: '이수진',
        workerCount: 8,
        workerNames: const <String>['이수진', '박지훈', '최영호'],
        materials: const <MaterialUsage>[
          MaterialUsage(name: '시멘트', quantity: 40, unit: '포'),
          MaterialUsage(name: '철근', quantity: 12, unit: '톤'),
          MaterialUsage(name: '합판', quantity: 30, unit: '장'),
        ],
        photos: const <SitePhoto>[
          SitePhoto(id: 'photo-1', caption: '기초 철근 배근', paletteIndex: 0),
          SitePhoto(id: 'photo-2', caption: '콘크리트 타설', paletteIndex: 1),
          SitePhoto(id: 'photo-3', caption: '안전 점검', paletteIndex: 4),
        ],
        memo: '오전에 2층 슬래브 철근 배근 완료. 오후 타설은 레미콘 3대 도착 후 진행 예정.',
        createdAt: today.add(const Duration(hours: 18, minutes: 10)),
      ),
      SiteLog(
        id: 'log-2',
        projectId: 'p2',
        date: today,
        author: '박지훈',
        workerCount: 4,
        workerNames: const <String>['박지훈', '최영호'],
        materials: const <MaterialUsage>[
          MaterialUsage(name: '목재', quantity: 25, unit: '장'),
          MaterialUsage(name: '못', quantity: 5, unit: 'kg'),
        ],
        photos: const <SitePhoto>[
          SitePhoto(id: 'photo-4', caption: '거푸집 조립', paletteIndex: 3),
          SitePhoto(id: 'photo-5', caption: '자재 적치 상태', paletteIndex: 2),
        ],
        memo: '1층 벽체 거푸집 조립 70% 진행. 자재는 내일 오전 추가 반입 필요.',
        createdAt: today.add(const Duration(hours: 17, minutes: 40)),
      ),
      // 어제 일지
      SiteLog(
        id: 'log-3',
        projectId: 'p1',
        date: today.subtract(const Duration(days: 1)),
        author: '김민수',
        workerCount: 7,
        workerNames: const <String>['김민수', '이수진'],
        materials: const <MaterialUsage>[
          MaterialUsage(name: '시멘트', quantity: 28, unit: '포'),
          MaterialUsage(name: '모래', quantity: 3.5, unit: '톤'),
        ],
        photos: const <SitePhoto>[
          SitePhoto(id: 'photo-6', caption: '기초 철근 배근', paletteIndex: 0),
        ],
        memo: '1층 바닥 정리 및 기초 철근 배근 착수.',
        createdAt: today.subtract(const Duration(days: 1)).add(const Duration(hours: 18)),
      ),
      // 그저께 일지
      SiteLog(
        id: 'log-4',
        projectId: 'p2',
        date: today.subtract(const Duration(days: 2)),
        author: '김민수',
        workerCount: 3,
        workerNames: const <String>['김민수'],
        materials: const <MaterialUsage>[
          MaterialUsage(name: '레미콘', quantity: 6, unit: '대'),
          MaterialUsage(name: '철근', quantity: 4, unit: '톤'),
        ],
        photos: const <SitePhoto>[
          SitePhoto(id: 'photo-7', caption: '콘크리트 타설', paletteIndex: 1),
          SitePhoto(id: 'photo-8', caption: '배관 · 전기 작업', paletteIndex: 5),
        ],
        memo: '기초 콘크리트 타설 완료. 양생 3일 예정.',
        createdAt: today.subtract(const Duration(days: 2)).add(const Duration(hours: 17, minutes: 30)),
      ),
      // 5일 전 (완료 프로젝트)
      SiteLog(
        id: 'log-5',
        projectId: 'p3',
        date: today.subtract(const Duration(days: 5)),
        author: '최영호',
        workerCount: 2,
        workerNames: const <String>['최영호'],
        materials: const <MaterialUsage>[
          MaterialUsage(name: '전선', quantity: 300, unit: 'm'),
        ],
        photos: const <SitePhoto>[
          SitePhoto(id: 'photo-9', caption: '배관 · 전기 작업', paletteIndex: 5),
        ],
        memo: '리모델링 마무리 전기 배선 정리. 최종 점검 완료.',
        createdAt: today.subtract(const Duration(days: 5)).add(const Duration(hours: 16)),
      ),
    ]);
  }

  /// 지난달 · 이번 달(어제까지)의 출근 기록을 채웁니다.
  /// 달력이 여러 날짜로 채워지고, 이전 달 이동도 확인할 수 있게 합니다.
  /// 오늘은 건드리지 않습니다. (출근하기 전 상태 유지)
  void _seedAttendanceHistory(CompanyWorkspace workspace, DateTime today) {
    final DateTime lastMonth = DateTime(today.year, today.month - 1, 1);
    _seedAttendanceMonth(
      workspace,
      demoEmployeeName,
      lastMonth.year,
      lastMonth.month,
      today,
      skipEvery: 11,
      extraSaturday: true,
    );
    _seedAttendanceMonth(
      workspace,
      demoEmployeeName,
      today.year,
      today.month,
      today,
      skipEvery: 11,
      extraSaturday: true,
    );

    // 동료 직원들의 지난달 · 이번 달(어제까지) 기록 — 관리자 모드 [직원 출근] 리스트에서
    // 사람마다 월별 출근일수가 다르게 보이도록 휴무일과 출근 시각을 조금씩 어긋나게 넣습니다.
    _seedAttendanceMonth(
      workspace,
      '이수진',
      lastMonth.year,
      lastMonth.month,
      today,
      skipEvery: 9,
      skipOffset: 1,
      extraSaturday: false,
      minuteShift: 4,
    );
    _seedAttendanceMonth(
      workspace,
      '박지훈',
      lastMonth.year,
      lastMonth.month,
      today,
      skipEvery: 8,
      skipOffset: 0,
      extraSaturday: true,
      minuteShift: 7,
    );
    _seedAttendanceMonth(
      workspace,
      '최영호',
      lastMonth.year,
      lastMonth.month,
      today,
      skipEvery: 0,
      extraSaturday: true,
      minuteShift: 1,
    );

    // 이번 달도 어제까지 같이 채워 둡니다. (이번 달을 봤을 때 동료가 0일로만 보이지 않게)
    _seedAttendanceMonth(
      workspace,
      '이수진',
      today.year,
      today.month,
      today,
      skipEvery: 9,
      skipOffset: 1,
      extraSaturday: false,
      minuteShift: 4,
    );
    _seedAttendanceMonth(
      workspace,
      '박지훈',
      today.year,
      today.month,
      today,
      skipEvery: 8,
      skipOffset: 0,
      extraSaturday: true,
      minuteShift: 7,
    );
    _seedAttendanceMonth(
      workspace,
      '최영호',
      today.year,
      today.month,
      today,
      skipEvery: 0,
      extraSaturday: true,
      minuteShift: 1,
    );
  }

  /// 한 달치 출근 기록 — 평일 위주로 채우고, [extraSaturday] 를 켜면 두 번째 토요일도 출근합니다.
  /// [skipEvery] 가 1 이상이면 `(일 + skipOffset) % skipEvery == 0` 인 평일을 휴무로 비워,
  /// 직원마다 출근일수가 조금씩 다르게 보이게 합니다. [minuteShift] 는 출근 시각 차이입니다.
  void _seedAttendanceMonth(
    CompanyWorkspace workspace,
    String employee,
    int year,
    int month,
    DateTime today, {
    int skipEvery = 11,
    int skipOffset = 0,
    bool extraSaturday = true,
    int minuteShift = 0,
  }) {
    const List<int> checkInMinutes = <int>[2, 15, 0, 8, 22, 5, 18, 11];

    final DateTime firstDay = DateTime(year, month, 1);
    final int lastDay = DateTime(year, month + 1, 0).day;
    int slot = month;

    for (int dayNumber = 1; dayNumber <= lastDay; dayNumber++) {
      final DateTime day = DateTime(year, month, dayNumber);
      if (!day.isBefore(today)) break;
      if (day.weekday == DateTime.saturday || day.weekday == DateTime.sunday) {
        continue;
      }
      if (skipEvery > 0 && (dayNumber + skipOffset) % skipEvery == 0) {
        continue;
      }
      final int index = slot % checkInMinutes.length;
      workspace.attendance.add(
        AttendanceRecord(
          id: 'att-h${twoDigits(month)}${twoDigits(dayNumber)}-$employee',
          employeeName: employee,
          checkIn: day.add(
            Duration(hours: 8, minutes: checkInMinutes[index] + minuteShift),
          ),
        ),
      );
      slot++;
    }

    // 두 번째 토요일도 출근 (주말 기록도 달력에 보이도록)
    if (extraSaturday) {
      DateTime saturday = firstDay;
      while (saturday.weekday != DateTime.saturday) {
        saturday = saturday.add(const Duration(days: 1));
      }
      saturday = saturday.add(const Duration(days: 7));
      if (saturday.month == month && saturday.isBefore(today)) {
        workspace.attendance.add(
          AttendanceRecord(
            id: 'att-h${twoDigits(month)}${twoDigits(saturday.day)}-$employee',
            employeeName: employee,
            checkIn: saturday.add(
              Duration(hours: 8, minutes: 30 + minuteShift),
            ),
          ),
        );
      }
    }
  }
}

/// AppScope — InheritedNotifier 로 AppState 를 위젯 트리에 공급합니다.
///
/// - build 안에서는 `AppScope.of(context)` : 상태가 바뀌면 자동 리빌드
/// - 콜백/이벤트 안에서는 `AppScope.read(context)` : 리빌드 없이 읽기만
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({
    super.key,
    required AppState state,
    required super.child,
  }) : super(notifier: state);

  static AppState of(BuildContext context) {
    final AppScope? scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope 가 위젯 트리에 없습니다.');
    return scope!.notifier!;
  }

  static AppState read(BuildContext context) {
    final AppScope? scope = context.getInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope 가 위젯 트리에 없습니다.');
    return scope!.notifier!;
  }
}

// -----------------------------------------------------------------------------
// [4] 공통 위젯
// -----------------------------------------------------------------------------

/// 흰 배경 + 둥근 모서리 + 얇은 테두리의 기본 카드.
/// (Material + InkWell 이라서 탭하면 물결 효과도 그대로 나옵니다)
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.color,
    this.onTap,
    this.borderColor,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final VoidCallback? onTap;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color cardColor = color ??
        (theme.colorScheme.brightness == Brightness.light
            ? Colors.white
            : theme.colorScheme.surfaceContainerLow);

    return Material(
      color: cardColor,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: borderColor ?? theme.colorScheme.outlineVariant),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// 섹션 제목 + 설명 (+ 오른쪽 액세서리)
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    this.dense = false,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                title,
                style: (dense ? theme.textTheme.titleSmall : theme.textTheme.titleMedium)
                    ?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -0.2),
              ),
              if (subtitle != null) ...<Widget>[
                const SizedBox(height: 3),
                Text(
                  subtitle!,
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
              ],
            ],
          ),
        ),
        if (trailing != null) ...<Widget>[const SizedBox(width: 8), trailing!],
      ],
    );
  }
}

/// 상태 배지 (진행중 / 완료 / 출근 ...)
class StatusPill extends StatelessWidget {
  const StatusPill({
    super.key,
    required this.label,
    required this.color,
    this.icon,
  });

  final String label;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: icon == null ? 10 : 8, vertical: 5),
      decoration: BoxDecoration(
        color: color.withAlpha(30),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Icon(icon, size: 12, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.1,
            ),
          ),
        ],
      ),
    );
  }
}

/// 현장 사진 썸네일 — 실제 사진([SitePhoto.bytes] 또는 예전 문서의 [SitePhoto.url])이
/// 있으면 그 사진을 그리고, 없으면 예전처럼 팔레트 샘플 카드를 그립니다. [SitePhoto.bytes] 는
/// Firestore 사진 문서(base64)를 디코딩한 값입니다.
class PhotoThumb extends StatelessWidget {
  const PhotoThumb({
    super.key,
    required this.photo,
    this.size = 88,
    this.radius = 14,
    this.onTap,
    this.onDelete,
  });

  final SitePhoto photo;
  final double size;
  final double radius;
  final VoidCallback? onTap;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final Widget thumb = ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            _content(context),
            if (photo.caption.isNotEmpty)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(7, 12, 7, 6),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: <Color>[Colors.transparent, Colors.black54],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                  ),
                  child: Text(
                    photo.caption,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            if (onDelete != null)
              Positioned(
                top: 4,
                right: 4,
                child: GestureDetector(
                  onTap: onDelete,
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: const BoxDecoration(
                      color: Colors.black45,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.close_rounded,
                        size: 13, color: Colors.white),
                  ),
                ),
              ),
          ],
        ),
      ),
    );

    if (onTap == null) return thumb;
    return GestureDetector(onTap: onTap, child: thumb);
  }

  /// 사진 본문 — 압축된 바이트 → 예전 Storage 주소 → 샘플 카드 순으로 고릅니다.
  Widget _content(BuildContext context) {
    final Uint8List? bytes = photo.bytes;
    if (bytes != null) {
      return Image.memory(
        bytes,
        fit: BoxFit.cover,
        gaplessPlayback: true,
        errorBuilder: (BuildContext _, Object _, StackTrace? _) => _sampleCard(),
      );
    }
    final String? url = photo.url;
    if (url != null && url.isNotEmpty) {
      return Image.network(
        url,
        fit: BoxFit.cover,
        loadingBuilder: (
          BuildContext context,
          Widget child,
          ImageChunkEvent? progress,
        ) {
          if (progress == null) return child;
          return Container(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            alignment: Alignment.center,
            child: const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          );
        },
        errorBuilder: (BuildContext _, Object _, StackTrace? _) => _sampleCard(),
      );
    }
    return _sampleCard();
  }

  /// 실제 사진이 없을 때 쓰는 그라데이션 샘플 카드
  Widget _sampleCard() {
    final List<Color> palette =
        kPhotoPalettes[photo.paletteIndex % kPhotoPalettes.length];
    final IconData icon = kPhotoIcons[photo.paletteIndex % kPhotoIcons.length];
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: palette,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Center(
        child: Icon(icon, size: size.isFinite ? size * 0.3 : 48, color: Colors.white70),
      ),
    );
  }
}

/// 대시보드 KPI 카드
class KpiCard extends StatelessWidget {
  const KpiCard({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.unit,
    required this.tone,
  });

  final IconData icon;
  final String label;
  final String value;
  final String unit;
  final Color tone;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: tone.withAlpha(28),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: tone),
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: <Widget>[
              Flexible(
                child: Text(
                  value,
                  maxLines: 1,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.8,
                  ),
                ),
              ),
              const SizedBox(width: 2),
              Text(
                unit,
                style: theme.textTheme.labelMedium
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelSmall
                ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

/// 비어 있는 목록을 안내하는 카드
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      child: Column(
        children: <Widget>[
          Icon(icon, size: 34, color: theme.colorScheme.outline),
          const SizedBox(height: 12),
          Text(
            title,
            style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            message,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall
                ?.copyWith(color: theme.colorScheme.onSurfaceVariant, height: 1.4),
          ),
        ],
      ),
    );
  }
}

/// 원형 아이콘 + 한 줄 정보 (주소, 발주처 등)
class InfoLine extends StatelessWidget {
  const InfoLine({super.key, required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Icon(icon, size: 15, color: theme.colorScheme.onSurfaceVariant),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: theme.textTheme.bodySmall
                ?.copyWith(color: theme.colorScheme.onSurfaceVariant, height: 1.35),
          ),
        ),
      ],
    );
  }
}

// -----------------------------------------------------------------------------
// [5] 날짜 · 시간 포맷 유틸
// -----------------------------------------------------------------------------

const List<String> _kWeekdays = <String>['월', '화', '수', '목', '금', '토', '일'];

String twoDigits(int value) => value.toString().padLeft(2, '0');

/// 08:05
String formatTime(DateTime time) => '${twoDigits(time.hour)}:${twoDigits(time.minute)}';

/// 2026.11.30
String formatDate(DateTime date) =>
    '${date.year}.${twoDigits(date.month)}.${twoDigits(date.day)}';

/// 2026년 11월 30일 (월)
String formatKoreanDate(DateTime date) => '${date.year}년 ${date.month}월 ${date.day}일 '
    '(${_kWeekdays[date.weekday - 1]})';

/// 12월 2일 (수) — 대시보드 일별 인원처럼 좁은 줄에 쓰는 날짜
/// (올해가 아니면 앞에 연도를 붙입니다)
String compactKoreanDate(DateTime date) {
  final String body =
      '${date.month}월 ${date.day}일 (${_kWeekdays[date.weekday - 1]})';
  return date.year == DateTime.now().year ? body : '${date.year}년 $body';
}

/// 같은 날짜인지 비교
bool isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// 같은 달인지 비교 (달력 월 이동용)
bool isSameMonth(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month;

/// 날짜만 비교하기 위한 값 (연·월·일)
DateTime dayOf(DateTime date) => DateTime(date.year, date.month, date.day);

/// 필터/드롭다운에서 선택된 프로젝트를 안전하게 결정합니다.
/// (선택값이 완료 처리되어 목록에서 빠졌다면 첫 진행중 프로젝트로 대체)
Project? resolveProject(AppState state, String? preferredId) {
  final List<Project> active = state.activeProjects;
  if (active.isEmpty) return null;
  for (final Project p in active) {
    if (p.id == preferredId) return p;
  }
  return active.first;
}

/// 기준 날짜를 오늘/어제 같은 친근한 이름으로 표시
String friendlyDateLabel(DateTime date) {
  final DateTime today = dayOf(DateTime.now());
  final String raw = formatKoreanDate(date);
  final int diff = today.difference(dayOf(date)).inDays;
  if (diff == 0) return '오늘 · $raw';
  if (diff == 1) return '어제 · $raw';
  return raw;
}

// -----------------------------------------------------------------------------
// [6] 로그인 · 회원가입 화면 + 앱 셸
// -----------------------------------------------------------------------------
//
//  ▶ 흐름
//    로그인 전 → AuthScreen   (로그인 / 회원가입 / 데모 체험)
//    로그인 후 → RootShell    (계정 역할에 맞는 화면)
//
//  ▶ 업체(Company) 단위
//    사업자가 가입하면 업체와 업체 코드가 만들어지고, 그 업체의 빈 공간이 열립니다.
//    직원은 업체 코드를 입력해 같은 업체로 들어옵니다.
// -----------------------------------------------------------------------------

/// 이메일 형식 검사 — 문제가 있으면 화면에 보여 줄 안내 문구를 돌려줍니다.
String? validateEmail(String email) {
  final String value = email.trim();
  if (value.isEmpty) return '이메일을 입력해 주세요.';
  final RegExp pattern = RegExp(r'^[\w.+-]+@[\w-]+\.[\w.-]+$');
  if (!pattern.hasMatch(value)) {
    return '이메일 형식이 올바르지 않습니다. 예: you@example.com';
  }
  return null;
}

/// 비밀번호 검사 (Firebase 기준 6자 이상)
String? validatePassword(String password) {
  if (password.isEmpty) return '비밀번호를 입력해 주세요.';
  if (password.length < 6) return '비밀번호는 6자 이상 입력해 주세요.';
  return null;
}

/// 로그인 상태에 따라 화면을 고르는 지점 (로그인 전 → 로그인 화면, 후 → 앱 셸)
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final AppState state = AppScope.of(context);

    // 저장된 로그인(Firebase 세션)을 확인하는 동안은 스플래시를 보여 줍니다.
    if (!state.sessionReady) return const SessionLoadingScreen();

    final Account? account = state.currentAccount;

    if (account == null) return const AuthScreen();

    // 계정이 바뀌면 셸 상태(선택 탭 · 모드)를 새로 시작합니다.
    //
    // 직원/관리자 전환 탭은
    //   · 데모 사업자 계정(체험용)
    //   · 사업자가 관리자 권한을 준 직원 (hasAdminAccess)
    // 에게 열립니다. 일반 직원은 직원 화면만 보입니다.
    // 사업자(role.isOwner)는 관리자 화면만 쓰므로, 지금처럼 역할 안내 줄을 보여 주고
    // 대신 '직원 관리자 권한 설정' 으로 직원 권한을 관리합니다.
    final bool isOwner = account.role.isOwner;
    return RootShell(
      key: ValueKey<String>(account.id),
      initialMode: isOwner ? AppMode.admin : AppMode.employee,
      allowModeSwitch: isOwner ? account.isDemo : account.hasAdminAccess,
    );
  }
}

/// 앱을 새로 열었을 때(새로고침 포함) 저장된 로그인 세션을 확인하는 동안 보이는 화면.
class SessionLoadingScreen extends StatelessWidget {
  const SessionLoadingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: <Color>[Color(0xFF0E3457), Color(0xFF1F64A8)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: 62,
                height: 62,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: <Color>[Color(0xFF2C7BE5), Color(0xFF63B0F2)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Icon(Icons.apartment_rounded,
                    color: Colors.white, size: 32),
              ),
              const SizedBox(height: 22),
              const SizedBox(
                width: 26,
                height: 26,
                child: CircularProgressIndicator(
                  strokeWidth: 2.6,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                '로그인 정보를 불러오는 중…',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class RootShell extends StatefulWidget {
  const RootShell({
    super.key,
    this.initialMode = AppMode.employee,
    this.allowModeSwitch = true,
  });

  /// 로그인한 계정 역할에 맞는 첫 화면 모드
  final AppMode initialMode;

  /// 직원/관리자 화면을 오갈 수 있는지 (데모 사업자 계정만 true)
  final bool allowModeSwitch;

  @override
  State<RootShell> createState() => _RootShellState();
}

class _RootShellState extends State<RootShell> {
  // `late` 라서 첫 build 시점에 widget 이 준 초기 모드로 채워집니다.
  late AppMode _mode = widget.initialMode;

  // 직원 모드 탭 인덱스 / 관리자 모드 탭 인덱스를 따로 기억합니다.
  int _employeeTab = 0;
  int _adminTab = 0;

  /// IndexedStack 은 화면 5개를 모두 살려두므로,
  /// 모드를 오가도 입력 중이던 일지 내용이 사라지지 않습니다.
  /// (관리자 탭 0=대시보드, 1=직원 출근, 2=프로젝트 → 스택 2,3,4)
  ///
  /// 지금 그리고 있는 모드 — 전환 탭이 없는 계정(일반 직원 · 실제 사업자)은
  /// 역할에 맞는 모드로만 그립니다. 사업자가 권한을 거둬 가도 관리자 화면에
  /// 남지 않습니다.
  AppMode get _activeMode =>
      widget.allowModeSwitch ? _mode : widget.initialMode;

  int get _stackIndex =>
      _activeMode == AppMode.employee ? _employeeTab : 2 + _adminTab;

  int get _navIndex => _activeMode == AppMode.employee ? _employeeTab : _adminTab;

  bool get _showProjectFab =>
      _activeMode == AppMode.admin && _adminTab == 2;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final AppState state = AppScope.of(context);
    final Account? account = state.currentAccount;
    final Company? company = state.currentCompany;

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 66,
        titleSpacing: 20,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            const Text('오늘도 출근'),
            const SizedBox(height: 2),
            Text(
              '현장 · 인력 관리',
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w500,
                letterSpacing: 0.2,
              ),
            ),
          ],
        ),
        actions: <Widget>[
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Tooltip(
              message: '내 계정 · 업체 정보',
              child: InkWell(
                onTap: () => _openProfileSheet(context, state),
                customBorder: const CircleBorder(),
                child: CircleAvatar(
                  radius: 18,
                  backgroundColor: theme.colorScheme.primaryContainer,
                  child: Text(
                    state.currentUserName.substring(0, 1),
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: theme.colorScheme.onPrimaryContainer,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(58),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: widget.allowModeSwitch
                ? SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<AppMode>(
                      showSelectedIcon: false,
                      segments: const <ButtonSegment<AppMode>>[
                        ButtonSegment<AppMode>(
                          value: AppMode.employee,
                          label: Text('직원 모드'),
                          icon: Icon(Icons.badge_outlined, size: 18),
                        ),
                        ButtonSegment<AppMode>(
                          value: AppMode.admin,
                          label: Text('관리자 모드'),
                          icon: Icon(Icons.space_dashboard_outlined, size: 18),
                        ),
                      ],
                      selected: <AppMode>{_activeMode},
                      onSelectionChanged: (Set<AppMode> selection) {
                        setState(() => _mode = selection.first);
                      },
                    ),
                  )
                : _RoleBanner(
                    account: account,
                    company: company,
                  ),
          ),
        ),
      ),
      body: IndexedStack(
        index: _stackIndex,
        children: const <Widget>[
          EmployeeCheckInTab(),
          EmployeeLogTab(),
          AdminDashboardTab(),
          AdminAttendanceTab(),
          AdminProjectsTab(),
        ],
      ),
      floatingActionButton: _showProjectFab
          ? FloatingActionButton.extended(
              onPressed: () => _openCreateProjectDialog(context),
              icon: const Icon(Icons.add_rounded),
              label: const Text('프로젝트 생성'),
            )
          : null,
      // 하단 탭(NavigationBar) 아래, 화면 맨 밑에 광고 배너 자리(lib/ad_banner.dart)를 둡니다.
      // 직원 모드 · 관리자 모드 어느 탭에서도 같은 자리를 지키고, 화면 내용
      // (입력창 · 스크롤)은 탭 위쪽 영역에서만 그려져 가려지지 않습니다.
      // NavigationBar 는 아래 여백(홈 인디케이터)을 직접 잡지 않게 하고, 그 여백은
      // 맨 아래 배너가 SafeArea 로 이어받아 아이폰 하단 홈 바와 겹치지 않게 합니다.
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          MediaQuery.removePadding(
            context: context,
            removeBottom: true,
            child: NavigationBar(
            selectedIndex: _navIndex,
            onDestinationSelected: (int index) {
              setState(() {
                if (_activeMode == AppMode.employee) {
                  _employeeTab = index;
                } else {
                  _adminTab = index;
                }
              });
            },
            destinations: _activeMode == AppMode.employee
                ? const <NavigationDestination>[
                    NavigationDestination(
                      icon: Icon(Icons.fingerprint_outlined),
                      selectedIcon: Icon(Icons.fingerprint),
                      label: '출근 체크',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.edit_note_outlined),
                      selectedIcon: Icon(Icons.edit_note),
                      label: '현장 일지',
                    ),
                  ]
                : const <NavigationDestination>[
                    NavigationDestination(
                      icon: Icon(Icons.dashboard_outlined),
                      selectedIcon: Icon(Icons.dashboard),
                      label: '대시보드',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.how_to_reg_outlined),
                      selectedIcon: Icon(Icons.how_to_reg),
                      label: '직원 출근',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.apartment_outlined),
                      selectedIcon: Icon(Icons.apartment),
                      label: '프로젝트',
                    ),
                  ],
            ),
          ),
          SafeArea(
            top: false,
            child: const AdBannerSlot(),
          ),
        ],
      ),
    );
  }

  Future<void> _openProfileSheet(BuildContext context, AppState state) async {
    // 바텀시트는 Navigator 위에 열려 AppScope 바깥입니다. 상태는 직접 넘깁니다.
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (BuildContext sheetContext) => ProfileSheet(state: state),
    );
  }

  Future<void> _openCreateProjectDialog(BuildContext context) async {
    final _ProjectDraft? draft = await showDialog<_ProjectDraft>(
      context: context,
      builder: (BuildContext dialogContext) => const CreateProjectDialog(),
    );
    if (draft == null) return;
    if (!context.mounted) return;

    final AppState state = AppScope.read(context);
    final Project project = state.addProject(
      name: draft.name,
      address: draft.address.isEmpty ? '주소 미등록' : draft.address,
      client: draft.client.isEmpty ? '발주처 미등록' : draft.client,
      startDate: draft.startDate,
    );

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('‘${project.name}’ 프로젝트가 추가되었습니다.')),
    );
  }
}

/// 실제 가입 계정으로 로그인했을 때 모드 전환 자리에 보이는 안내 줄
/// — 본인 역할의 화면만 열려 있다는 것을 분명히 보여 줍니다.
class _RoleBanner extends StatelessWidget {
  const _RoleBanner({required this.account, required this.company});

  final Account? account;
  final Company? company;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final bool isOwner = account?.role.isOwner ?? false;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: scheme.primaryContainer.withAlpha(130),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: <Widget>[
          Icon(
            isOwner
                ? Icons.admin_panel_settings_rounded
                : Icons.badge_rounded,
            size: 18,
            color: scheme.onPrimaryContainer,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              isOwner ? '사업자 계정 · 관리자 화면' : '직원 계정 · 직원 화면',
              style: theme.textTheme.labelLarge?.copyWith(
                color: scheme.onPrimaryContainer,
                fontWeight: FontWeight.w700,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (company != null)
            Flexible(
              child: Text(
                company!.name,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: scheme.onPrimaryContainer.withAlpha(190),
                  fontWeight: FontWeight.w600,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
        ],
      ),
    );
  }
}

/// 업체명 + 업체 코드 카드 (관리자 대시보드 상단 · 프로필 시트)
///
/// [onManagePermissions] 를 넘기면 카드 아래에 `직원 관리자 권한 설정` 버튼이
/// 생깁니다. (사업자 계정에서만 넘깁니다)
class CompanyCodeCard extends StatelessWidget {
  const CompanyCodeCard({
    super.key,
    required this.company,
    this.onManagePermissions,
  });

  final Company company;

  /// '직원 관리자 권한 설정' 버튼을 눌렀을 때 — null 이면 버튼을 그리지 않습니다.
  final VoidCallback? onManagePermissions;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: scheme.primaryContainer,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.apartment_rounded,
                  color: scheme.onPrimaryContainer,
                  size: 24,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      '우리 업체',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      company.name,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 5),
                    Row(
                      children: <Widget>[
                        Text(
                          '업체 코드',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: 7),
                        Flexible(
                          child: Text(
                            company.code,
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: scheme.primary,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.8,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '링크로 보내면 직원 가입 때 코드가 자동 입력됩니다',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                        fontSize: 11,
                        height: 1.2,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => copyToClipboard(
                  context,
                  buildInviteLink(company.code),
                  message: '초대 링크가 복사되었습니다. 직원이 열면 업체 코드가 자동 입력돼요',
                ),
                icon: const Icon(Icons.link_rounded, size: 18),
                tooltip: '초대 링크 복사',
                style: IconButton.styleFrom(
                  backgroundColor: scheme.surfaceContainerHighest,
                  foregroundColor: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              key: const Key('copy-company-code-only'),
              onPressed: () => copyToClipboard(
                context,
                company.code,
                message: '업체 코드 ${company.code} 를 복사했습니다',
              ),
              icon: const Icon(Icons.vpn_key_outlined, size: 15),
              label: const Text('코드만 복사'),
              style: TextButton.styleFrom(
                foregroundColor: scheme.onSurfaceVariant,
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                minimumSize: const Size(0, 30),
                textStyle: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          if (onManagePermissions != null) ...<Widget>[
            const SizedBox(height: 12),
            OutlinedButton.icon(
              key: const Key('manage-permissions-button'),
              onPressed: onManagePermissions,
              icon: const Icon(Icons.admin_panel_settings_outlined, size: 18),
              label: const Text('직원 관리자 권한 설정'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(42),
                foregroundColor: scheme.primary,
                side: BorderSide(color: scheme.primary.withAlpha(90)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                textStyle: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// 텍스트를 클립보드에 복사하고 안내 스낵바를 띄웁니다.
Future<void> copyToClipboard(
  BuildContext context,
  String text, {
  String message = '복사되었습니다',
}) async {
  try {
    await Clipboard.setData(ClipboardData(text: text));
  } catch (_) {
    // 브라우저가 클립보드를 막는 경우에도 화면은 그대로 둡니다.
  }
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}

/// 우측 상단 프로필 아바타 → 내 정보 · 업체 코드 · 로그아웃
class ProfileSheet extends StatelessWidget {
  const ProfileSheet({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final Account? account = state.currentAccount;
    final Company? company = state.currentCompany;
    if (account == null) return const SizedBox.shrink();

    final String roleText = account.role.isOwner
        ? '사업자 · 관리자'
        : '직원${account.jobTitle.isEmpty ? '' : ' · ${account.jobTitle}'}'
            '${account.hasAdminAccess ? ' · 관리자 권한' : ''}';

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                CircleAvatar(
                  radius: 24,
                  backgroundColor: scheme.primaryContainer,
                  child: Text(
                    account.name.substring(0, 1),
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: scheme.onPrimaryContainer,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        account.name,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        roleText,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                if (account.isDemo)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                    decoration: BoxDecoration(
                      color: scheme.secondaryContainer,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '데모 계정',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: scheme.onSecondaryContainer,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 18),
            if (company != null) CompanyCodeCard(company: company),
            const SizedBox(height: 14),
            Row(
              children: <Widget>[
                Text(
                  '이메일',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    account.loginId,
                    textAlign: TextAlign.right,
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              account.canUseAdminWorkspace
                  ? '위 카드의 링크를 직원에게 보내면 업체 코드 없이 바로 가입합니다.'
                  : '우리 업체 코드는 관리자에게 받으세요.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
                height: 1.4,
              ),
            ),
            // ── 직원 관리자 권한 설정 (사업자만) ────────────────────────
            if (state.canManageAdminPermissions) ...<Widget>[
              Material(
                color: scheme.primaryContainer.withAlpha(90),
                borderRadius: BorderRadius.circular(14),
                child: ListTile(
                  key: const Key('profile-manage-permissions'),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  leading: Icon(
                    Icons.admin_panel_settings_outlined,
                    color: scheme.onPrimaryContainer,
                  ),
                  title: Text(
                    '직원 관리자 권한 설정',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: scheme.onPrimaryContainer,
                    ),
                  ),
                  subtitle: Text(
                    '직원에게 관리자 화면을 열어 줄 수 있습니다',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onPrimaryContainer.withAlpha(200),
                    ),
                  ),
                  trailing: Icon(
                    Icons.chevron_right_rounded,
                    color: scheme.onPrimaryContainer,
                  ),
                  onTap: () => showEmployeePermissionSheet(context, state),
                ),
              ),
              const SizedBox(height: 12),
            ],
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: () {
                Navigator.of(context).pop();
                unawaited(state.signOut());
              },
              icon: const Icon(Icons.logout_rounded, size: 18),
              label: const Text('로그아웃 / 다른 계정으로 전환'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(50),
                foregroundColor: scheme.error,
                side: BorderSide(color: scheme.error.withAlpha(90)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                textStyle: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// '직원 관리자 권한 설정' 바텀시트를 엽니다. — 사업자 계정에서만 엽니다.
Future<void> showEmployeePermissionSheet(BuildContext context, AppState state) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    constraints: BoxConstraints(
      maxHeight: MediaQuery.sizeOf(context).height * 0.85,
    ),
    builder: (BuildContext sheetContext) => EmployeePermissionSheet(state: state),
  );
}

/// 직원 관리자 권한 설정 — 우리 업체 직원마다 관리자 권한 스위치를 켜고 끕니다.
///
/// · 사업자가 스위치를 켜면 그 직원은 직원 화면과 관리자 화면을 모두 쓸 수 있습니다.
/// · 권한을 줘도 그 직원은 회사 직원 명단(출근 체크 · 프로젝트 인원 배정)에 그대로 남습니다.
class EmployeePermissionSheet extends StatefulWidget {
  const EmployeePermissionSheet({super.key, required this.state});

  final AppState state;

  @override
  State<EmployeePermissionSheet> createState() =>
      _EmployeePermissionSheetState();
}

class _EmployeePermissionSheetState extends State<EmployeePermissionSheet> {
  /// 저장 중인 직원 uid — 그 줄의 스위치를 잠시 막습니다.
  final Set<String> _saving = <String>{};

  String? _status;
  bool _statusIsError = false;

  Future<void> _toggle(CompanyMember member, bool value) async {
    if (_saving.contains(member.uid)) return;
    setState(() {
      _saving.add(member.uid);
      _status = null;
    });

    final String? error = await widget.state.setMemberAdminAccess(
      member.uid,
      hasAdminAccess: value,
    );

    if (!mounted) return;
    final String message = error ??
        (value
            ? '${member.name} 님에게 관리자 권한을 주었습니다. 이제 직원 모드와 관리자 모드를 오갈 수 있습니다.'
            : '${member.name} 님의 관리자 권한을 껐습니다.');
    setState(() {
      _saving.remove(member.uid);
      _statusIsError = error != null;
      _status = message;
    });

    // 시트를 보고 있을 때는 위 상태 줄로, 다른 화면으로 나가도 알아보도록 스낵바로도 알립니다.
    ScaffoldMessenger.maybeOf(context)
        ?.showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return SafeArea(
      child: ListenableBuilder(
        listenable: widget.state,
        builder: (BuildContext context, Widget? child) {
          final List<CompanyMember> members =
              widget.state.employeesForPermission;

          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                child: Row(
                  children: <Widget>[
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: scheme.primaryContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.admin_panel_settings_outlined,
                        color: scheme.onPrimaryContainer,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            '직원 관리자 권한 설정',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.3,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '권한을 주면 그 직원이 직원 모드와 관리자 모드를 오갈 수 있습니다.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (_status != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                  child: _PermissionStatusBanner(
                    message: _status!,
                    isError: _statusIsError,
                  ),
                ),
              if (members.isEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 6, 20, 26),
                  child: Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      children: <Widget>[
                        Icon(
                          Icons.group_add_outlined,
                          color: scheme.onSurfaceVariant,
                          size: 28,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          '업체 코드로 직원이 가입하면 여기서 관리자 권한을 줄 수 있습니다',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                            height: 1.4,
                          ),
                        ),
                        if (widget.state.isCloudSession) ...<Widget>[
                          const SizedBox(height: 6),
                          Text(
                            '직원 목록을 불러오는 중일 수 있습니다.',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                )
              else ...<Widget>[
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                    itemCount: members.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (BuildContext context, int index) {
                      final CompanyMember member = members[index];
                      return _PermissionMemberRow(
                        member: member,
                        saving: _saving.contains(member.uid),
                        onChanged: (bool value) => _toggle(member, value),
                      );
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                  child: Text(
                    '관리자 권한을 줘도 그 직원은 직원 명단과 출근 체크에 그대로 남습니다.',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

/// 저장 결과를 시트 안에 보여 주는 줄 (초록 완료 / 빨간 실패)
class _PermissionStatusBanner extends StatelessWidget {
  const _PermissionStatusBanner({required this.message, required this.isError});

  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color color = isError ? theme.colorScheme.error : kAttendanceColor;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color.withAlpha(24),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withAlpha(80)),
      ),
      child: Row(
        children: <Widget>[
          Icon(
            isError ? Icons.error_outline_rounded : Icons.check_circle_rounded,
            size: 18,
            color: color,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: theme.textTheme.bodySmall?.copyWith(
                color: color,
                fontWeight: FontWeight.w700,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 권한 설정 목록의 직원 한 줄 — 이름 · 직책 · 이메일 · 현재 권한 배지 + 스위치
class _PermissionMemberRow extends StatelessWidget {
  const _PermissionMemberRow({
    required this.member,
    required this.saving,
    required this.onChanged,
  });

  final CompanyMember member;
  final bool saving;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final bool granted = member.hasAdminAccess;

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: granted ? scheme.primary.withAlpha(110) : scheme.outlineVariant,
        ),
      ),
      child: Row(
        children: <Widget>[
          CircleAvatar(
            radius: 19,
            backgroundColor: granted
                ? scheme.primaryContainer
                : scheme.surfaceContainerHighest,
            child: Text(
              member.name.isEmpty ? '?' : member.name.substring(0, 1),
              style: theme.textTheme.labelLarge?.copyWith(
                color: granted
                    ? scheme.onPrimaryContainer
                    : scheme.onSurfaceVariant,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Flexible(
                      child: Text(
                        member.name,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: granted
                            ? scheme.primary.withAlpha(24)
                            : scheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        granted ? '관리자' : '직원',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: granted ? scheme.primary : scheme.onSurfaceVariant,
                          fontWeight: FontWeight.w800,
                          fontSize: 10,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  member.email.isEmpty
                      ? member.roleLabel
                      : '${member.roleLabel} · ${member.email}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          if (saving)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 12),
              child: SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          else
            Switch(
              key: Key('permission-switch-${member.uid}'),
              value: granted,
              onChanged: onChanged,
            ),
        ],
      ),
    );
  }
}

/// 가입 · 로그인 안내 문구 (빨간 줄)
class _AuthError extends StatelessWidget {
  const _AuthError(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: 10, bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(Icons.error_outline_rounded, size: 16, color: scheme.error),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 12.5,
                height: 1.35,
                color: scheme.error,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Google 스타일 로그인 버튼 — 흰 배경 · 얇은 테두리 · 컬러 G 마크
class GoogleSignInButton extends StatelessWidget {
  const GoogleSignInButton({
    super.key,
    required this.onPressed,
    this.busy = false,
    this.label = 'Google로 계속하기',
  });

  final VoidCallback onPressed;

  /// 처리 중이면 막대 대신 진행 표시를 그립니다.
  final bool busy;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: Color(0xFFDADCE0)),
      ),
      child: InkWell(
        onTap: busy ? null : onPressed,
        child: SizedBox(
          height: 50,
          child: Center(
            child: busy
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: Color(0xFF4285F4),
                    ),
                  )
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      const GoogleGMark(size: 20),
                      const SizedBox(width: 10),
                      Text(
                        label,
                        style: const TextStyle(
                          color: Color(0xFF3C4043),
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.2,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

/// Google 'G' 마크 — 네 색 원호 + 오른쪽 가로 막대 (이미지 자산 없이 그립니다)
class GoogleGMark extends StatelessWidget {
  const GoogleGMark({super.key, this.size = 20});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: const _GoogleGMarkPainter()),
    );
  }
}

class _GoogleGMarkPainter extends CustomPainter {
  const _GoogleGMarkPainter();

  static const Color _blue = Color(0xFF4285F4);
  static const Color _red = Color(0xFFEA4335);
  static const Color _yellow = Color(0xFFFBBC05);
  static const Color _green = Color(0xFF34A853);

  @override
  void paint(Canvas canvas, Size size) {
    final double stroke = size.shortestSide * 0.21;
    final Offset center = Offset(size.width / 2, size.height / 2);
    final double radius = (size.shortestSide - stroke) / 2;
    final Rect rect = Rect.fromCircle(center: center, radius: radius);
    final Paint paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.butt;

    void arc(double startDegrees, double sweepDegrees, Color color) {
      paint.color = color;
      canvas.drawArc(
        rect,
        startDegrees * pi / 180,
        sweepDegrees * pi / 180,
        false,
        paint,
      );
    }

    // 빨강(위) · 파랑(오른쪽) · 노랑(아래) · 초록(왼쪽)
    arc(212, 116, _red);
    arc(-28, 62, _blue);
    arc(34, 76, _yellow);
    arc(110, 102, _green);

    // 오른쪽 가로 막대 — G 의 가운데 획
    canvas.drawRect(
      Rect.fromLTWH(center.dx, center.dy - stroke / 2, radius + stroke / 2, stroke),
      Paint()..color = _blue,
    );
  }

  @override
  bool shouldRepaint(covariant _GoogleGMarkPainter oldDelegate) => false;
}

/// 라벨 · 값 한 줄 (가입 완료 화면의 업체 정보)
class _AuthInfoRow extends StatelessWidget {
  const _AuthInfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        children: <Widget>[
          SizedBox(
            width: 64,
            child: Text(
              label,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

/// 로그인 · 회원가입 탭
enum _AuthTab { signIn, signUp }

/// 회원가입 역할
enum _SignUpRole { owner, employee }

/// 사업자등록번호 입력칸 — 숫자만 받아 `000-00-00000` 으로 자동 포맷합니다.
class BusinessNumberInputFormatter extends TextInputFormatter {
  const BusinessNumberInputFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final String digits = businessNumberDigits(newValue.text);
    final String limited =
        digits.length > 10 ? digits.substring(0, 10) : digits;
    final String text = formatBusinessNumber(limited);
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

/// 사업자등록번호 입력칸 + 입력 상태 안내
/// (사업자 가입 · Google 가입 마무리 화면에서 같이 씁니다)
class BusinessNumberField extends StatelessWidget {
  const BusinessNumberField({
    super.key,
    required this.controller,
    required this.fieldKey,
    this.onChanged,
  });

  final TextEditingController controller;
  final Key fieldKey;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final String digits = businessNumberDigits(controller.text);
    final bool complete = digits.length == 10;
    final bool valid = complete && isValidBusinessNumber(digits);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        TextField(
          key: fieldKey,
          controller: controller,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.next,
          inputFormatters: const <TextInputFormatter>[
            BusinessNumberInputFormatter(),
          ],
          decoration: InputDecoration(
            labelText: '사업자등록번호',
            hintText: '000-00-00000',
            prefixIcon: const Icon(Icons.badge_outlined),
            suffixIcon: !complete
                ? null
                : Icon(
                    valid ? Icons.check_circle_rounded : Icons.error_outline_rounded,
                    color: valid ? kAttendanceColor : scheme.error,
                  ),
          ),
          onChanged: onChanged,
        ),
        if (complete)
          Padding(
            padding: const EdgeInsets.only(top: 8, left: 4),
            child: Row(
              children: <Widget>[
                Icon(
                  valid ? Icons.check_circle_rounded : Icons.error_outline_rounded,
                  size: 15,
                  color: valid ? kAttendanceColor : scheme.error,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    valid
                        ? '사업자등록번호 확인됨'
                        : '사업자등록번호가 올바르지 않습니다. 숫자를 다시 확인해 주세요.',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: valid ? kAttendanceColor : scheme.error,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// 앱 첫 화면 — 로그인 · 회원가입 · 데모 체험
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  _AuthTab _tab = _AuthTab.signIn;
  _SignUpRole _role = _SignUpRole.owner;

  final TextEditingController _loginId = TextEditingController();
  final TextEditingController _loginPassword = TextEditingController();
  final TextEditingController _companyName = TextEditingController();
  final TextEditingController _ownerName = TextEditingController();
  final TextEditingController _ownerBusinessNumber = TextEditingController();
  final TextEditingController _ownerPassword = TextEditingController();
  final TextEditingController _joinCode = TextEditingController();
  final TextEditingController _joinName = TextEditingController();
  final TextEditingController _joinJobTitle = TextEditingController();
  final TextEditingController _joinLoginId = TextEditingController();
  final TextEditingController _joinPassword = TextEditingController();

  String? _signInError;
  String? _signUpError;

  /// Google 로그인 오류 안내 (버튼 아래)
  String? _googleError;

  /// Google 가입 마무리 화면 입력값
  final TextEditingController _googleName = TextEditingController();
  final TextEditingController _googleCompanyName = TextEditingController();
  final TextEditingController _googleBusinessNumber = TextEditingController();
  final TextEditingController _googleJoinCode = TextEditingController();
  final TextEditingController _googleJoinJobTitle = TextEditingController();
  _SignUpRole _googleRole = _SignUpRole.owner;

  /// 초대 링크(`?code=업체코드`)로 들어왔을 때 한 번만 채우기 위한 표시
  bool _inviteApplied = false;

  /// 이름 칸 기본값을 이미 채운 Google 계정 uid — 화면을 다시 그려도 입력을 지우지 않습니다.
  String? _googleNameUid;

  /// Google 가입 마무리 — 업체 코드 실시간 확인 결과
  Company? _googleCodeMatch;
  bool _googleCodeChecking = false;
  Timer? _googleCodeTimer;

  /// Firebase · 인메모리 처리 중 — 버튼을 잠그고 진행 표시를 보여 줍니다.
  bool _busy = false;

  /// 직원 가입 — 업체 코드 실시간 확인 결과
  Company? _codeMatch;
  bool _codeChecking = false;
  Timer? _codeLookupTimer;

  /// 사업자 가입 완료 → 업체 코드 발급 화면에 쓸 값
  Company? _issuedCompany;
  Account? _issuedAccount;

  @override
  void dispose() {
    _codeLookupTimer?.cancel();
    _googleCodeTimer?.cancel();
    _loginId.dispose();
    _loginPassword.dispose();
    _companyName.dispose();
    _ownerName.dispose();
    _ownerBusinessNumber.dispose();
    _ownerPassword.dispose();
    _joinCode.dispose();
    _joinName.dispose();
    _joinJobTitle.dispose();
    _joinLoginId.dispose();
    _joinPassword.dispose();
    _googleName.dispose();
    _googleCompanyName.dispose();
    _googleBusinessNumber.dispose();
    _googleJoinCode.dispose();
    _googleJoinJobTitle.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_inviteApplied) return;
    _inviteApplied = true;

    // 초대 링크(`.../?code=SITE-1234`)로 들어왔으면
    // 회원가입 → 직원 탭을 열고 업체 코드를 미리 채워 둡니다.
    final AppState state = AppScope.of(context);
    final String? invite = state.inviteCode;
    if (invite == null) return;
    _tab = _AuthTab.signUp;
    _role = _SignUpRole.employee;
    _joinCode.text = invite;
    // 업체 확인(조회)은 첫 화면을 그린 다음에 — 그사이 코드 칸에는 코드가 보입니다.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _onCodeChanged(state);
    });
  }

  /// 버튼 안의 진행 표시 — 처리 중이면 동그라미, 아니면 글자
  Widget _buttonLabel(String label) {
    if (!_busy) return Text(label);
    return SizedBox(
      width: 20,
      height: 20,
      child: CircularProgressIndicator(
        strokeWidth: 2.2,
        color: Theme.of(context).colorScheme.onPrimary,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final AppState state = AppScope.of(context);

    final Company? issued = _issuedCompany;
    final Account? issuedAccount = _issuedAccount;
    if (issued != null && issuedAccount != null) {
      return _buildIssuedCode(context, state, issued, issuedAccount);
    }

    // Google 인증은 끝났지만 users/{uid} 문서가 없으면 가입 마무리 화면으로
    final GoogleAuthUser? pendingGoogle = state.pendingGoogleUser;
    if (pendingGoogle != null) {
      return _buildGoogleSignUp(context, state, pendingGoogle);
    }

    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: <Color>[Color(0xFF0E3457), Color(0xFF1F64A8)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 28, 20, 28),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 470),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    _buildHero(),
                    const SizedBox(height: 22),
                    AppCard(
                      padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          if (state.canUseGoogleSignIn) ...<Widget>[
                            GoogleSignInButton(
                              key: const Key('auth-google-signin'),
                              busy: _busy,
                              onPressed: () => _submitGoogleSignIn(state),
                            ),
                            if (_googleError != null) _AuthError(_googleError!),
                            const SizedBox(height: 16),
                            Row(
                              children: <Widget>[
                                Expanded(
                                  child: Divider(
                                    color: theme.colorScheme.outlineVariant,
                                  ),
                                ),
                                Padding(
                                  padding:
                                      const EdgeInsets.symmetric(horizontal: 10),
                                  child: Text(
                                    '또는 이메일 계정으로',
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: Divider(
                                    color: theme.colorScheme.outlineVariant,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                          ],
                          SizedBox(
                            width: double.infinity,
                            child: SegmentedButton<_AuthTab>(
                              showSelectedIcon: false,
                              segments: const <ButtonSegment<_AuthTab>>[
                                ButtonSegment<_AuthTab>(
                                  value: _AuthTab.signIn,
                                  label: Text('로그인'),
                                ),
                                ButtonSegment<_AuthTab>(
                                  value: _AuthTab.signUp,
                                  label: Text('회원가입'),
                                ),
                              ],
                              selected: <_AuthTab>{_tab},
                              onSelectionChanged: (Set<_AuthTab> selection) {
                                setState(() {
                                  _tab = selection.first;
                                  _signInError = null;
                                  _signUpError = null;
                                });
                              },
                            ),
                          ),
                          const SizedBox(height: 18),
                          if (_tab == _AuthTab.signIn)
                            ..._buildSignIn(context, state)
                          else
                            ..._buildSignUp(context, state),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Center(
                      child: Text(
                        '업체 단위로 직원 · 현장 · 출근 기록이 나뉩니다',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: Colors.white70,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHero() {
    return Column(
      children: <Widget>[
        Container(
          width: 62,
          height: 62,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: <Color>[Color(0xFF2C7BE5), Color(0xFF63B0F2)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Icon(Icons.apartment_rounded,
              color: Colors.white, size: 32),
        ),
        const SizedBox(height: 14),
        const Text(
          '오늘도 출근',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white,
            fontSize: 26,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.8,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          '현장 · 인력 관리',
          style: TextStyle(
            color: Colors.white70,
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.2,
          ),
        ),
      ],
    );
  }

  // ── 로그인 ────────────────────────────────────────────────────────────────

  List<Widget> _buildSignIn(BuildContext context, AppState state) {
    final ThemeData theme = Theme.of(context);
    final Company? demoCompany =
        state.companyByCode(AppState.demoCompanyCode);
    final List<Account> registered =
        state.accounts.where((Account a) => !a.isDemo).toList();

    return <Widget>[
      Text(
        '이메일로 로그인',
        style: theme.textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w800,
          letterSpacing: -0.3,
        ),
      ),
      const SizedBox(height: 4),
      Text(
        '가입할 때 등록한 이메일과 비밀번호를 입력해 주세요.',
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
          height: 1.35,
        ),
      ),
      const SizedBox(height: 14),
      TextField(
        controller: _loginId,
        key: const Key('auth-login-id'),
        keyboardType: TextInputType.emailAddress,
        textInputAction: TextInputAction.next,
        autofillHints: const <String>[AutofillHints.email],
        decoration: const InputDecoration(
          labelText: '이메일',
          hintText: 'you@example.com',
          prefixIcon: Icon(Icons.mail_outline_rounded),
        ),
        onChanged: (_) {
          if (_signInError != null) setState(() => _signInError = null);
        },
      ),
      const SizedBox(height: 10),
      TextField(
        controller: _loginPassword,
        key: const Key('auth-login-password'),
        obscureText: true,
        textInputAction: TextInputAction.done,
        autofillHints: const <String>[AutofillHints.password],
        decoration: const InputDecoration(
          labelText: '비밀번호',
          hintText: '6자 이상',
          prefixIcon: Icon(Icons.lock_outline_rounded),
        ),
        onChanged: (_) {
          if (_signInError != null) setState(() => _signInError = null);
        },
        onSubmitted: (_) => _submitSignIn(state),
      ),
      if (_signInError != null)
        _AuthError(_signInError!)
      else
        const SizedBox(height: 12),
      FilledButton(
        key: const Key('auth-signin-submit'),
        onPressed: _busy ? null : () => _submitSignIn(state),
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(50),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 15,
          ),
        ),
        child: _buttonLabel('로그인'),
      ),
      if (registered.isNotEmpty) ...<Widget>[
        const SizedBox(height: 14),
        Text(
          '이 앱에서 가입한 계정',
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            for (final Account a in registered)
              ActionChip(
                avatar: Icon(
                  a.role.isOwner
                      ? Icons.admin_panel_settings_rounded
                      : Icons.badge_rounded,
                  size: 16,
                ),
                label: Text('${a.name} · ${a.role.workspaceLabel}'),
                onPressed: () {
                  setState(() {
                    _loginId.text = a.loginId;
                    _signInError = null;
                  });
                },
              ),
          ],
        ),
      ],
      const SizedBox(height: 18),
      Row(
        children: <Widget>[
          Expanded(
            child: Divider(color: theme.colorScheme.outlineVariant),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Text(
              '또는',
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Divider(color: theme.colorScheme.outlineVariant),
          ),
        ],
      ),
      const SizedBox(height: 14),
      Container(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHighest.withAlpha(150),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(Icons.bolt_rounded,
                    size: 18, color: theme.colorScheme.primary),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    '데모 업체로 바로 둘러보기',
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '업체 코드 ${AppState.demoCompanyCode} · ${demoCompany?.name ?? '테스트기업'}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                Expanded(
                  child: OutlinedButton(
                    key: const Key('demo-employee'),
                    onPressed: () =>
                        state.startDemoSession(role: UserRole.employee),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(42),
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      textStyle: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    child: const Text(
                      '${AppState.demoEmployeeName} · 직원',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton.tonal(
                    key: const Key('demo-owner'),
                    onPressed: () => state.startDemoSession(role: UserRole.owner),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(42),
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      textStyle: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    child: const Text(
                      '${AppState.demoOwnerName} · 관리자',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ];
  }

  // ── 회원가입 ──────────────────────────────────────────────────────────────

  List<Widget> _buildSignUp(BuildContext context, AppState state) {
    return <Widget>[
      SizedBox(
        width: double.infinity,
        child: SegmentedButton<_SignUpRole>(
          showSelectedIcon: false,
          segments: const <ButtonSegment<_SignUpRole>>[
            ButtonSegment<_SignUpRole>(
              value: _SignUpRole.owner,
              label: Text('사업자 가입'),
            ),
            ButtonSegment<_SignUpRole>(
              value: _SignUpRole.employee,
              label: Text('직원 가입'),
            ),
          ],
          selected: <_SignUpRole>{_role},
          onSelectionChanged: (Set<_SignUpRole> selection) {
            setState(() {
              _role = selection.first;
              _signUpError = null;
            });
          },
        ),
      ),
      const SizedBox(height: 16),
      if (_role == _SignUpRole.owner)
        ..._buildOwnerFields(context, state)
      else
        ..._buildEmployeeFields(context, state),
    ];
  }

  List<Widget> _buildOwnerFields(BuildContext context, AppState state) {
    final ThemeData theme = Theme.of(context);

    return <Widget>[
      Text(
        '사업자(관리자) 가입',
        style: theme.textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w800,
          letterSpacing: -0.3,
        ),
      ),
      const SizedBox(height: 4),
      Text(
        '가입하면 우리 업체만의 업체 코드가 발급됩니다.',
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
          height: 1.35,
        ),
      ),
      const SizedBox(height: 14),
      TextField(
        controller: _companyName,
        key: const Key('auth-company-name'),
        textInputAction: TextInputAction.next,
        decoration: const InputDecoration(
          labelText: '회사명',
          hintText: '예: 테스트기업',
          prefixIcon: Icon(Icons.apartment_outlined),
        ),
      ),
      const SizedBox(height: 10),
      TextField(
        controller: _ownerName,
        key: const Key('auth-owner-name'),
        textInputAction: TextInputAction.next,
        decoration: const InputDecoration(
          labelText: '대표자(관리자) 이름',
          hintText: '예: 김대표',
          prefixIcon: Icon(Icons.person_outline_rounded),
        ),
      ),
      const SizedBox(height: 10),
      BusinessNumberField(
        controller: _ownerBusinessNumber,
        fieldKey: const Key('auth-owner-business-number'),
        onChanged: (_) => setState(() {
          if (_signUpError != null) _signUpError = null;
        }),
      ),
      const SizedBox(height: 10),
      TextField(
        controller: _loginId,
        key: const Key('auth-owner-login-id'),
        keyboardType: TextInputType.emailAddress,
        textInputAction: TextInputAction.next,
        autofillHints: const <String>[AutofillHints.email],
        decoration: const InputDecoration(
          labelText: '이메일',
          hintText: 'you@example.com',
          prefixIcon: Icon(Icons.mail_outline_rounded),
        ),
        onChanged: (_) {
          if (_signUpError != null) setState(() => _signUpError = null);
        },
      ),
      const SizedBox(height: 10),
      TextField(
        controller: _ownerPassword,
        key: const Key('auth-owner-password'),
        obscureText: true,
        autofillHints: const <String>[AutofillHints.newPassword],
        decoration: const InputDecoration(
          labelText: '비밀번호',
          hintText: '6자 이상',
          prefixIcon: Icon(Icons.lock_outline_rounded),
        ),
        onChanged: (_) {
          if (_signUpError != null) setState(() => _signUpError = null);
        },
      ),
      if (_signUpError != null)
        _AuthError(_signUpError!)
      else
        const SizedBox(height: 14),
      FilledButton(
        key: const Key('auth-owner-submit'),
        onPressed: _busy ? null : () => _submitOwnerSignUp(state),
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(50),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 15,
          ),
        ),
        child: _buttonLabel('가입하고 업체 코드 받기'),
      ),
    ];
  }

  List<Widget> _buildEmployeeFields(BuildContext context, AppState state) {
    final ThemeData theme = Theme.of(context);
    final bool hasCode = _joinCode.text.trim().isNotEmpty;
    final Company? matched = _matchedCompanyFor(state);
    final bool unknownCode = hasCode && !_codeChecking && matched == null;

    return <Widget>[
      Text(
        '직원 가입',
        style: theme.textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w800,
          letterSpacing: -0.3,
        ),
      ),
      const SizedBox(height: 4),
      Text(
        '사업자에게 받은 업체 코드를 입력하면 같은 업체로 들어갑니다.',
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
          height: 1.35,
        ),
      ),
      const SizedBox(height: 14),
      TextField(
        controller: _joinCode,
        key: const Key('auth-join-code'),
        textCapitalization: TextCapitalization.characters,
        style: const TextStyle(
          fontWeight: FontWeight.w800,
          letterSpacing: 1.2,
        ),
        decoration: InputDecoration(
          labelText: '업체 코드',
          hintText: '예: SITE-1234',
          prefixIcon: const Icon(Icons.vpn_key_outlined),
          suffixIcon: hasCode
              ? (_codeChecking
                  ? const Padding(
                      padding: EdgeInsets.all(14),
                      child: SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  : Icon(
                      matched != null
                          ? Icons.check_circle_rounded
                          : Icons.error_outline_rounded,
                      color: matched != null
                          ? kAttendanceColor
                          : theme.colorScheme.error,
                    ))
              : null,
        ),
        onChanged: (_) => _onCodeChanged(state),
      ),
      if (hasCode)
        Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 2),
          child: Row(
            children: <Widget>[
              Icon(
                matched != null
                    ? Icons.check_circle_rounded
                    : Icons.error_outline_rounded,
                size: 15,
                color: matched != null
                    ? kAttendanceColor
                    : theme.colorScheme.error,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  _codeChecking
                      ? '업체 코드 확인 중…'
                      : (matched != null
                          ? '업체 확인 · ${matched.name}'
                          : '등록되지 않은 업체 코드입니다'),
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: matched != null
                        ? kAttendanceColor
                        : theme.colorScheme.error,
                  ),
                ),
              ),
            ],
          ),
        ),
      const SizedBox(height: 10),
      TextField(
        controller: _joinName,
        key: const Key('auth-join-name'),
        textInputAction: TextInputAction.next,
        decoration: const InputDecoration(
          labelText: '이름',
          hintText: '예: 김민수',
          prefixIcon: Icon(Icons.person_outline_rounded),
        ),
      ),
      const SizedBox(height: 10),
      TextField(
        controller: _joinJobTitle,
        key: const Key('auth-join-job-title'),
        textInputAction: TextInputAction.next,
        decoration: const InputDecoration(
          labelText: '직책 (선택)',
          hintText: '예: 철근 · 콘크리트',
          prefixIcon: Icon(Icons.work_outline_rounded),
        ),
      ),
      const SizedBox(height: 10),
      TextField(
        controller: _joinLoginId,
        key: const Key('auth-join-login-id'),
        keyboardType: TextInputType.emailAddress,
        textInputAction: TextInputAction.next,
        autofillHints: const <String>[AutofillHints.email],
        decoration: const InputDecoration(
          labelText: '이메일',
          hintText: 'you@example.com',
          prefixIcon: Icon(Icons.mail_outline_rounded),
        ),
        onChanged: (_) {
          if (_signUpError != null) setState(() => _signUpError = null);
        },
      ),
      const SizedBox(height: 10),
      TextField(
        controller: _joinPassword,
        key: const Key('auth-join-password'),
        obscureText: true,
        autofillHints: const <String>[AutofillHints.newPassword],
        decoration: const InputDecoration(
          labelText: '비밀번호',
          hintText: '6자 이상',
          prefixIcon: Icon(Icons.lock_outline_rounded),
        ),
        onChanged: (_) {
          if (_signUpError != null) setState(() => _signUpError = null);
        },
      ),
      if (_signUpError != null)
        _AuthError(_signUpError!)
      else if (unknownCode)
        const SizedBox(height: 14)
      else
        const SizedBox(height: 14),
      FilledButton(
        key: const Key('auth-join-submit'),
        onPressed: _busy ? null : () => _submitEmployeeSignUp(state),
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(50),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 15,
          ),
        ),
        child: _buttonLabel('가입 완료'),
      ),
    ];
  }

  /// 업체 코드 입력에 대한 확인 결과 — 인메모리 모드는 즉시, Firebase 는 조회 결과
  Company? _matchedCompanyFor(AppState state) {
    if (!state.isCloudMode) return state.companyByCode(_joinCode.text);
    final Company? match = _codeMatch;
    if (match == null) return null;
    // 입력이 바뀌었으면 이전 결과는 쓰지 않습니다.
    if (match.code.replaceAll(RegExp(r'[\s-]'), '').toUpperCase() !=
        _joinCode.text.replaceAll(RegExp(r'[\s-]'), '').toUpperCase()) {
      return null;
    }
    return match;
  }

  /// 업체 코드 실시간 확인 — 350ms 쉬었다가 Firestore companies 를 조회합니다.
  void _onCodeChanged(AppState state) {
    final String code = _joinCode.text.trim();
    _codeLookupTimer?.cancel();
    if (code.isEmpty) {
      setState(() {
        _codeMatch = null;
        _codeChecking = false;
      });
      return;
    }
    if (!state.isCloudMode) {
      setState(() {
        _codeMatch = state.companyByCode(code);
        _codeChecking = false;
      });
      return;
    }
    // 데모 업체 코드는 메모리에 있으므로 바로 확인됩니다.
    final Company? local = state.companyByCode(code);
    if (local != null) {
      setState(() {
        _codeMatch = local;
        _codeChecking = false;
      });
      return;
    }
    setState(() {
      _codeMatch = null;
      _codeChecking = true;
    });
    _codeLookupTimer = Timer(const Duration(milliseconds: 350), () async {
      final Company? found = await state.lookupCompanyByCode(code);
      if (!mounted) return;
      if (_joinCode.text.trim() != code) return; // 그사이 입력이 바뀜
      setState(() {
        _codeMatch = found;
        _codeChecking = false;
      });
    });
  }

  // ── 동작 ──────────────────────────────────────────────────────────────────

  Future<void> _submitSignIn(AppState state) async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _signInError = null;
    });
    String? error;
    try {
      error = await state.signInWithPassword(
        email: _loginId.text,
        password: _loginPassword.text,
      );
    } catch (caught) {
      error = friendlyFirestoreError(caught);
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _signInError = error;
    });
  }

  /// Google 로그인 — 이미 가입한 계정이면 바로 들어가고,
  /// 처음이면 상태에 대기 계정이 뜨면서 [build] 가 가입 마무리 화면을 그립니다.
  Future<void> _submitGoogleSignIn(AppState state) async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _googleError = null;
      _signInError = null;
      _signUpError = null;
    });
    String? error;
    try {
      error = await state.signInWithGoogle();
    } catch (caught) {
      error = friendlyFirestoreError(caught);
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _googleError = error;
      // Google 로그인은 역할 선택이 가입 마무리 화면에 있어서 항상 로그인 탭에서 시작합니다.
      _tab = _AuthTab.signIn;
    });
  }

  Future<void> _submitOwnerSignUp(AppState state) async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _signUpError = null;
    });
    SignupResult? result;
    try {
      result = await state.createCompanyAccount(
        companyName: _companyName.text,
        ownerName: _ownerName.text,
        businessNumber: _ownerBusinessNumber.text,
        email: _loginId.text,
        password: _ownerPassword.text,
      );
    } catch (caught) {
      result = SignupResult.failure(friendlyFirestoreError(caught));
    }
    if (!mounted) return;
    if (!result.isSuccess) {
      setState(() {
        _busy = false;
        _signUpError = result!.error;
      });
      return;
    }
    final SignupResult success = result;
    setState(() {
      _busy = false;
      _signUpError = null;
      _issuedCompany = success.company;
      _issuedAccount = success.account;
    });
  }

  Future<void> _submitEmployeeSignUp(AppState state) async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _signUpError = null;
    });
    SignupResult? result;
    try {
      result = await state.joinCompany(
        code: _joinCode.text,
        name: _joinName.text,
        email: _joinLoginId.text,
        password: _joinPassword.text,
        jobTitle: _joinJobTitle.text,
      );
    } catch (caught) {
      result = SignupResult.failure(friendlyFirestoreError(caught));
    }
    if (!mounted) return;
    if (!result.isSuccess) {
      setState(() {
        _busy = false;
        _signUpError = result!.error;
      });
      return;
    }
    setState(() {
      _busy = false;
      _signUpError = null;
    });
    state.startSession(result.account!);
  }

  // ── Google 가입 마무리 — 이름 · 역할 · 업체 ────────────────────────────────

  Widget _buildGoogleSignUp(
    BuildContext context,
    AppState state,
    GoogleAuthUser googleUser,
  ) {
    final ThemeData theme = Theme.of(context);

    // 처음 보여 줄 때 이름 칸을 Google 프로필 이름으로 채웁니다. (수정 가능)
    if (_googleNameUid != googleUser.uid) {
      _googleNameUid = googleUser.uid;
      _googleName.text = googleUser.suggestedName;
      _googleCompanyName.clear();
      _googleBusinessNumber.clear();
      _googleJoinCode.clear();
      _googleJoinJobTitle.clear();
      _googleRole = _SignUpRole.owner;
      _googleError = null;
      _googleCodeMatch = null;
      _googleCodeChecking = false;

      // 초대 링크(`?code=...`)로 들어왔다면 직원 가입에 코드를 그대로 이어 줍니다.
      final String? invite = state.inviteCode;
      if (invite != null) {
        _googleRole = _SignUpRole.employee;
        _googleJoinCode.text = invite;
        _googleCodeChecking = state.isCloudMode;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          _onGoogleCodeChanged(state);
        });
      }
    }

    final bool isOwner = _googleRole == _SignUpRole.owner;
    final bool hasCode = _googleJoinCode.text.trim().isNotEmpty;
    final Company? matched = _googleMatchedCompany(state);

    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: <Color>[Color(0xFF0E3457), Color(0xFF1F64A8)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 470),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Center(
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(12, 8, 14, 8),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: const <Widget>[
                            GoogleGMark(size: 18),
                            SizedBox(width: 8),
                            Text(
                              'Google 계정으로 인증됨',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF3C4043),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'Google 가입 마무리',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.6,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${googleUser.email}\n처음 로그인한 계정입니다. 아래 정보만 확인하면 바로 시작합니다.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                        height: 1.45,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 18),
                    AppCard(
                      padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          TextField(
                            controller: _googleName,
                            key: const Key('google-signup-name'),
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(
                              labelText: '이름',
                              hintText: '예: 김대표',
                              prefixIcon: Icon(Icons.person_outline_rounded),
                            ),
                            onChanged: (_) {
                              if (_googleError != null) {
                                setState(() => _googleError = null);
                              }
                            },
                          ),
                          const SizedBox(height: 16),
                          SizedBox(
                            width: double.infinity,
                            child: SegmentedButton<_SignUpRole>(
                              key: const Key('google-signup-role'),
                              showSelectedIcon: false,
                              segments: const <ButtonSegment<_SignUpRole>>[
                                ButtonSegment<_SignUpRole>(
                                  value: _SignUpRole.owner,
                                  label: Text('사업자(관리자)'),
                                ),
                                ButtonSegment<_SignUpRole>(
                                  value: _SignUpRole.employee,
                                  label: Text('직원'),
                                ),
                              ],
                              selected: <_SignUpRole>{_googleRole},
                              onSelectionChanged: (Set<_SignUpRole> selection) {
                                setState(() {
                                  _googleRole = selection.first;
                                  _googleError = null;
                                });
                              },
                            ),
                          ),
                          const SizedBox(height: 14),
                          if (isOwner)
                            ...<Widget>[
                              TextField(
                                controller: _googleCompanyName,
                                key: const Key('google-signup-company'),
                                textInputAction: TextInputAction.done,
                                decoration: const InputDecoration(
                                  labelText: '회사명',
                                  hintText: '예: 테스트기업',
                                  prefixIcon: Icon(Icons.apartment_outlined),
                                ),
                                onChanged: (_) {
                                  if (_googleError != null) {
                                    setState(() => _googleError = null);
                                  }
                                },
                              ),
                              const SizedBox(height: 8),
                              Text(
                                '가입을 마치면 우리 업체만의 업체 코드(SITE-XXXX)가 자동으로 발급됩니다.',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                  height: 1.35,
                                ),
                              ),
                              const SizedBox(height: 10),
                              BusinessNumberField(
                                controller: _googleBusinessNumber,
                                fieldKey:
                                    const Key('google-signup-business-number'),
                                onChanged: (_) => setState(() {
                                  if (_googleError != null) _googleError = null;
                                }),
                              ),
                            ]
                          else
                            ...<Widget>[
                              TextField(
                                controller: _googleJoinCode,
                                key: const Key('google-signup-code'),
                                textCapitalization:
                                    TextCapitalization.characters,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.2,
                                ),
                                decoration: InputDecoration(
                                  labelText: '업체 코드',
                                  hintText: '예: SITE-1234',
                                  prefixIcon:
                                      const Icon(Icons.vpn_key_outlined),
                                  suffixIcon: hasCode
                                      ? (_googleCodeChecking
                                          ? const Padding(
                                              padding: EdgeInsets.all(14),
                                              child: SizedBox(
                                                width: 16,
                                                height: 16,
                                                child:
                                                    CircularProgressIndicator(
                                                  strokeWidth: 2,
                                                ),
                                              ),
                                            )
                                          : Icon(
                                              matched != null
                                                  ? Icons.check_circle_rounded
                                                  : Icons
                                                      .error_outline_rounded,
                                              color: matched != null
                                                  ? kAttendanceColor
                                                  : theme.colorScheme.error,
                                            ))
                                      : null,
                                ),
                                onChanged: (_) => _onGoogleCodeChanged(state),
                              ),
                              if (hasCode)
                                Padding(
                                  padding:
                                      const EdgeInsets.only(top: 8, bottom: 2),
                                  child: Row(
                                    children: <Widget>[
                                      Icon(
                                        matched != null
                                            ? Icons.check_circle_rounded
                                            : Icons.error_outline_rounded,
                                        size: 15,
                                        color: matched != null
                                            ? kAttendanceColor
                                            : theme.colorScheme.error,
                                      ),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          _googleCodeChecking
                                              ? '업체 코드 확인 중…'
                                              : (matched != null
                                                  ? '업체 확인 · ${matched.name}'
                                                  : '등록되지 않은 업체 코드입니다'),
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w700,
                                            color: matched != null
                                                ? kAttendanceColor
                                                : theme.colorScheme.error,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              const SizedBox(height: 10),
                              TextField(
                                controller: _googleJoinJobTitle,
                                key: const Key('google-signup-job-title'),
                                textInputAction: TextInputAction.done,
                                decoration: const InputDecoration(
                                  labelText: '직책 (선택)',
                                  hintText: '예: 철근 · 콘크리트',
                                  prefixIcon: Icon(Icons.work_outline_rounded),
                                ),
                              ),
                            ],
                          if (_googleError != null)
                            _AuthError(_googleError!)
                          else
                            const SizedBox(height: 14),
                          FilledButton(
                            key: const Key('google-signup-submit'),
                            onPressed:
                                _busy ? null : () => _submitGoogleSignUp(state),
                            style: FilledButton.styleFrom(
                              minimumSize: const Size.fromHeight(50),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                              textStyle: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                              ),
                            ),
                            child: _buttonLabel('가입 완료'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextButton(
                      key: const Key('google-signup-cancel'),
                      onPressed: _busy ? null : () => _cancelGoogleSignUp(state),
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white70,
                      ),
                      child: const Text('취소'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Google 가입 마무리 화면의 업체 코드 확인 결과 — 입력이 바뀌었으면 이전 결과는 버립니다.
  Company? _googleMatchedCompany(AppState state) {
    if (!state.isCloudMode) return state.companyByCode(_googleJoinCode.text);
    final Company? match = _googleCodeMatch;
    if (match == null) return null;
    if (_normalizeCode(match.code) != _normalizeCode(_googleJoinCode.text)) {
      return null;
    }
    return match;
  }

  static String _normalizeCode(String code) =>
      code.replaceAll(RegExp(r'[\s-]'), '').toUpperCase();

  /// 업체 코드 실시간 확인 — 350ms 쉬었다가 Firestore companies 를 조회합니다.
  void _onGoogleCodeChanged(AppState state) {
    final String code = _googleJoinCode.text.trim();
    _googleCodeTimer?.cancel();
    if (code.isEmpty) {
      setState(() {
        _googleCodeMatch = null;
        _googleCodeChecking = false;
      });
      return;
    }
    if (!state.isCloudMode) {
      setState(() {
        _googleCodeMatch = state.companyByCode(code);
        _googleCodeChecking = false;
      });
      return;
    }
    final Company? local = state.companyByCode(code);
    if (local != null) {
      setState(() {
        _googleCodeMatch = local;
        _googleCodeChecking = false;
      });
      return;
    }
    setState(() {
      _googleCodeMatch = null;
      _googleCodeChecking = true;
    });
    _googleCodeTimer = Timer(const Duration(milliseconds: 350), () async {
      final Company? found = await state.lookupCompanyByCode(code);
      if (!mounted) return;
      if (_googleJoinCode.text.trim() != code) return; // 그사이 입력이 바뀜
      setState(() {
        _googleCodeMatch = found;
        _googleCodeChecking = false;
      });
    });
  }

  Future<void> _submitGoogleSignUp(AppState state) async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _googleError = null;
    });
    SignupResult? result;
    try {
      if (_googleRole == _SignUpRole.owner) {
        result = await state.completeGoogleSignUpAsOwner(
          companyName: _googleCompanyName.text,
          name: _googleName.text,
          businessNumber: _googleBusinessNumber.text,
        );
      } else {
        result = await state.completeGoogleSignUpAsEmployee(
          code: _googleJoinCode.text,
          name: _googleName.text,
          jobTitle: _googleJoinJobTitle.text,
        );
      }
    } catch (caught) {
      result = SignupResult.failure(friendlyFirestoreError(caught));
    }
    if (!mounted) return;
    if (!result.isSuccess) {
      setState(() {
        _busy = false;
        _googleError = result!.error;
      });
      return;
    }
    // 가입이 끝나면 상태가 로그인으로 바뀌어 AuthGate 가 바로 앱 화면을 그립니다.
    setState(() {
      _busy = false;
      _googleError = null;
      _googleNameUid = null;
    });
  }

  Future<void> _cancelGoogleSignUp(AppState state) async {
    await state.cancelGoogleSignUp();
  }

  // ── 사업자 가입 완료 — 업체 코드 발급 화면 ────────────────────────────────

  Widget _buildIssuedCode(
    BuildContext context,
    AppState state,
    Company company,
    Account account,
  ) {
    final ThemeData theme = Theme.of(context);

    return Scaffold(
      backgroundColor: const Color(0xFFF2F4F8),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 32, 20, 28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 470),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Center(
                    child: Container(
                      width: 66,
                      height: 66,
                      decoration: const BoxDecoration(
                        color: kAttendanceColor,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.check_rounded,
                          color: Colors.white, size: 38),
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    '가입이 완료되었습니다',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.6,
                      color: Color(0xFF14233A),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${company.name} 업체 공간이 새로 열렸습니다.\n아래 초대 링크로 직원을 부를 수 있습니다.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 13.5,
                      height: 1.45,
                      color: Color(0xFF55637A),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 22),
                  Container(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(22),
                      gradient: const LinearGradient(
                        colors: <Color>[Color(0xFF14406F), Color(0xFF2C7BE5)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    child: Column(
                      children: <Widget>[
                        const Text(
                          '우리 업체 코드',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.4,
                          ),
                        ),
                        const SizedBox(height: 8),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            company.code,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 34,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 2.4,
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          '링크를 보내면 직원 가입 때 코드가 자동 입력됩니다',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 12.5,
                          ),
                        ),
                        const SizedBox(height: 14),
                        FilledButton.icon(
                          key: const Key('issued-code-copy'),
                          onPressed: () => copyToClipboard(
                            context,
                            buildInviteLink(company.code),
                            message:
                                '초대 링크가 복사되었습니다. 직원이 열면 업체 코드가 자동 입력돼요',
                          ),
                          icon: const Icon(Icons.link_rounded, size: 18),
                          label: const Text('초대 링크 복사'),
                          style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(44),
                            backgroundColor: Colors.white,
                            foregroundColor: const Color(0xFF14406F),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            textStyle:
                                const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                        TextButton.icon(
                          key: const Key('issued-code-copy-code-only'),
                          onPressed: () => copyToClipboard(
                            context,
                            company.code,
                            message: '업체 코드 ${company.code} 를 복사했습니다',
                          ),
                          icon: const Icon(Icons.vpn_key_outlined, size: 15),
                          label: const Text('코드만 복사'),
                          style: TextButton.styleFrom(
                            foregroundColor: Colors.white70,
                            visualDensity: VisualDensity.compact,
                            textStyle: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  AppCard(
                    child: Column(
                      children: <Widget>[
                        _AuthInfoRow(label: '업체명', value: company.name),
                        Divider(color: theme.colorScheme.outlineVariant),
                        _AuthInfoRow(label: '대표자', value: company.ownerName),
                        if (company.businessNumberLabel.isNotEmpty) ...<Widget>[
                          Divider(color: theme.colorScheme.outlineVariant),
                          _AuthInfoRow(
                            label: '사업자등록번호',
                            value: company.businessNumberLabel,
                          ),
                        ],
                        Divider(color: theme.colorScheme.outlineVariant),
                        _AuthInfoRow(label: '이메일', value: account.loginId),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  FilledButton(
                    key: const Key('auth-start-admin'),
                    onPressed: () => state.startSession(account),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      textStyle: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    child: const Text('관리자 화면 시작하기'),
                  ),
                  const SizedBox(height: 6),
                  TextButton(
                    onPressed: () => setState(() {
                      _issuedCompany = null;
                      _issuedAccount = null;
                      _tab = _AuthTab.signIn;
                      _loginId.text = account.loginId;
                    }),
                    child: const Text('로그인 화면으로 돌아가기'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// [7] 직원 모드 ① — 출근 체크
// -----------------------------------------------------------------------------

class EmployeeCheckInTab extends StatefulWidget {
  const EmployeeCheckInTab({super.key});

  @override
  State<EmployeeCheckInTab> createState() => _EmployeeCheckInTabState();
}

class _EmployeeCheckInTabState extends State<EmployeeCheckInTab> {
  /// 달력에 보여줄 달 (항상 1일로 맞춤)
  late DateTime _visibleMonth;

  /// 달력에서 선택된 날짜 (하단 상세 카드에 표시)
  late DateTime _selectedDay;

  @override
  void initState() {
    super.initState();
    final DateTime today = dayOf(DateTime.now());
    _visibleMonth = DateTime(today.year, today.month);
    _selectedDay = today;
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  /// 이전 달(-1) / 다음 달(+1) 로 이동합니다.
  /// 이동한 달에 오늘이 있으면 오늘을, 아니면 그 달 1일을 선택합니다.
  void _changeMonth(int delta) {
    final DateTime moved =
        DateTime(_visibleMonth.year, _visibleMonth.month + delta);
    final DateTime today = dayOf(DateTime.now());
    setState(() {
      _visibleMonth = moved;
      _selectedDay = isSameMonth(moved, today) ? today : moved;
    });
  }

  /// 달력에서 날짜를 누르면 그 날짜의 출근 등록/취소 시트를 띄웁니다.
  /// (화면 아래에 상세 카드를 붙여 두지 않고, 필요한 순간에만 엽니다)
  Future<void> _openDaySheet(AppState state, DateTime day) async {
    final DateTime target = dayOf(day);
    setState(() => _selectedDay = target);

    final ThemeData theme = Theme.of(context);
    final _AttendanceAction? action =
        await showModalBottomSheet<_AttendanceAction>(
      context: context,
      showDragHandle: true,
      backgroundColor: theme.colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (BuildContext sheetContext) => AttendanceDaySheet(
        day: target,
        record: state.recordForDay(state.currentUserName, target),
      ),
    );
    if (action == null || !mounted) return;

    switch (action) {
      case _AttendanceAction.checkIn:
        _registerDay(state, target);
      case _AttendanceAction.cancel:
        await _cancelDay(state, target);
    }
  }

  /// 오늘이 있는 달로 돌아가 오늘을 선택합니다.
  void _focusToday() {
    final DateTime today = dayOf(DateTime.now());
    setState(() {
      _visibleMonth = DateTime(today.year, today.month);
      _selectedDay = today;
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppState state = AppScope.of(context);
    final DateTime now = DateTime.now();

    final AttendanceRecord? todayRecord =
        state.todayRecordFor(state.currentUserName);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: <Widget>[
        // ── 히어로 카드: 오늘 날짜 · 직원명 · 출근 상태 · 출근 버튼 ──────
        // 직원은 출근할 때 현장을 고르지 않습니다.
        // 날짜·이름·상태·버튼만 한 카드에 깔끔하게 놓습니다.
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: const LinearGradient(
              colors: <Color>[Color(0xFF14406F), Color(0xFF2C7BE5)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  const Icon(Icons.calendar_today_rounded,
                      size: 14, color: Colors.white70),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      formatKoreanDate(now),
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  _heroStatusBadge(todayRecord),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                '${state.currentUserName}님, 안녕하세요',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.6,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _heroMessage(todayRecord),
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 18),
              _TimeBlock(
                label: '출근',
                time: todayRecord == null
                    ? '--:--'
                    : formatTime(todayRecord.checkIn),
                icon: Icons.login_rounded,
                active: todayRecord != null,
                color: kAttendanceColor,
                onDark: true,
              ),
              const SizedBox(height: 18),
              FilledButton.icon(
                onPressed: todayRecord == null
                    ? () {
                        final bool registered = state.checkIn();
                        if (!registered) return;
                        _focusToday();
                        _showSnack(
                            '출근이 등록되었습니다 · ${formatTime(DateTime.now())}');
                      }
                    : null,
                icon: Icon(
                  todayRecord == null
                      ? Icons.fingerprint
                      : Icons.check_circle_rounded,
                  size: 20,
                ),
                label: Text(todayRecord == null ? '출근하기' : '출근 완료'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                  backgroundColor: Colors.white,
                  foregroundColor: const Color(0xFF14406F),
                  disabledBackgroundColor: Colors.white.withAlpha(38),
                  disabledForegroundColor: Colors.white70,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
              // 오늘 출근을 실수로 눌렀을 때 상단에서 바로 되돌릴 수 있게 합니다.
              if (todayRecord != null) ...<Widget>[
                const SizedBox(height: 4),
                TextButton.icon(
                  onPressed: () => _cancelDay(state, dayOf(now)),
                  icon: const Icon(Icons.undo_rounded, size: 16),
                  label: const Text('출근 취소'),
                  style: TextButton.styleFrom(
                    minimumSize: const Size.fromHeight(40),
                    foregroundColor: Colors.white70,
                    textStyle: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 20),

        // ── 월간 출근 달력 (날짜를 누르면 출근 등록/취소 시트가 열립니다) ──
        SectionHeader(
          title: '출근 기록',
          subtitle: '${state.currentUserName}님의 월간 출근 달력',
          dense: true,
          trailing: TextButton(
            onPressed: _focusToday,
            style: TextButton.styleFrom(
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 10),
            ),
            child: const Text('오늘'),
          ),
        ),
        const SizedBox(height: 8),
        MonthlyAttendanceCalendar(
          visibleMonth: _visibleMonth,
          selectedDay: _selectedDay,
          workedDayCount: state.workedDayCountInMonth(
            state.currentUserName,
            _visibleMonth,
          ),
          recordOf: (DateTime day) =>
              state.recordForDay(state.currentUserName, day),
          onSelectDay: (DateTime day) => _openDaySheet(state, day),
          onPreviousMonth: () => _changeMonth(-1),
          onNextMonth: () => _changeMonth(1),
        ),
        const SizedBox(height: 12),
        Center(
          child: Text(
            '달력에서 날짜를 누르면 출근 등록 · 취소를 할 수 있어요',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  fontSize: 11.5,
                ),
          ),
        ),
      ],
    );
  }

  /// 달력에서 선택한 날짜로 출근을 등록합니다. (과거 빠진 날 포함)
  void _registerDay(AppState state, DateTime day) {
    final String label = formatKoreanDate(day);
    final bool registered = state.checkIn(day: day);
    if (!registered) {
      _showSnack('이미 출근이 등록된 날짜입니다.');
      return;
    }
    _showSnack('$label 출근이 등록되었습니다.');
  }

  /// 출근 완료된 날짜를 '미출근'으로 되돌립니다.
  /// 달력 점 · 이 달 근무일 · 오늘 출근 인원 KPI 가 즉시 다시 그려집니다.
  Future<void> _cancelDay(AppState state, DateTime day) async {
    final DateTime target = dayOf(day);
    final String label = formatKoreanDate(target);

    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        final ThemeData theme = Theme.of(dialogContext);
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          title: const Text('출근을 취소할까요?'),
          content: Text(
            '$label 출근 기록이 미출근으로 바뀝니다.\n'
            '달력·이 달 근무일·오늘 출근 인원에 바로 반영됩니다.',
            style: theme.textTheme.bodySmall?.copyWith(height: 1.5),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('그대로 두기'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: FilledButton.styleFrom(
                backgroundColor: theme.colorScheme.error,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text('출근 취소'),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !mounted) return;

    final bool removed = state.cancelCheckIn(day: target);
    if (!mounted) return;
    _showSnack(
      removed
          ? '$label 출근을 취소했습니다. 미출근으로 바뀌었습니다.'
          : '취소할 출근 기록이 없습니다.',
    );
  }

  /// 히어로 카드 문구 — 현장 이름 없이 오늘의 출근 상태만 말합니다.
  String _heroMessage(AttendanceRecord? record) {
    if (record == null) {
      return '오늘은 아직 출근 전이에요. 아래 버튼을 눌러 출근을 등록하세요.';
    }
    return '출근 ${formatTime(record.checkIn)}에 등록되었습니다. 오늘도 안전하게 작업하세요.';
  }

  /// 히어로 카드 오른쪽 상태 배지 (어두운 배경용)
  Widget _heroStatusBadge(AttendanceRecord? record) {
    final String label = record == null ? '출근 전' : '출근 완료';
    final IconData icon =
        record == null ? Icons.schedule_rounded : Icons.check_circle_rounded;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(30),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white24),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 12, color: Colors.white),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.1,
            ),
          ),
        ],
      ),
    );
  }
}

/// 월간 출근 달력 — 외부 패키지 없이 GridView 로 그립니다.
/// 날짜를 누르면 [onSelectDay] 로 선택이 바뀌고,
/// 그 날짜의 출근 등록 · 취소는 [AttendanceDaySheet] 바텀시트에서 합니다.
class MonthlyAttendanceCalendar extends StatelessWidget {
  const MonthlyAttendanceCalendar({
    super.key,
    required this.visibleMonth,
    required this.selectedDay,
    required this.workedDayCount,
    required this.recordOf,
    required this.onSelectDay,
    required this.onPreviousMonth,
    required this.onNextMonth,
  });

  /// 달력에 표시하는 달 (1일 기준)
  final DateTime visibleMonth;

  /// 현재 선택된 날짜
  final DateTime selectedDay;

  /// 그 달의 근무 일수 (헤더 요약)
  final int workedDayCount;

  /// 날짜별 출근 기록 조회 (기록이 없으면 null)
  final AttendanceRecord? Function(DateTime day) recordOf;

  final ValueChanged<DateTime> onSelectDay;
  final VoidCallback onPreviousMonth;
  final VoidCallback onNextMonth;

  /// 일요일부터 시작하는 요일 라벨
  static const List<String> _weekdayLabels = <String>[
    '일',
    '월',
    '화',
    '수',
    '목',
    '금',
    '토',
  ];
  static const Color _sundayColor = Color(0xFFD64545);
  static const Color _saturdayColor = Color(0xFF2C7BE5);

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final DateTime firstDay =
        DateTime(visibleMonth.year, visibleMonth.month, 1);
    final int leadingBlanks = firstDay.weekday % 7; // 일요일(7) → 0
    final int daysInMonth =
        DateTime(visibleMonth.year, visibleMonth.month + 1, 0).day;
    final int cellCount = ((leadingBlanks + daysInMonth + 6) ~/ 7) * 7;

    return AppCard(
      padding: const EdgeInsets.fromLTRB(10, 6, 10, 12),
      child: Column(
        children: <Widget>[
          _buildMonthHeader(theme),
          const SizedBox(height: 4),
          Row(
            children: <Widget>[
              for (int i = 0; i < 7; i++)
                Expanded(
                  child: Center(
                    child: Text(
                      _weekdayLabels[i],
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: switch (i) {
                          0 => _sundayColor,
                          6 => _saturdayColor,
                          _ => theme.colorScheme.onSurfaceVariant,
                        },
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 2,
              crossAxisSpacing: 2,
              mainAxisExtent: 50,
            ),
            itemCount: cellCount,
            itemBuilder: (BuildContext context, int index) {
              final int dayNumber = index - leadingBlanks + 1;
              if (dayNumber < 1 || dayNumber > daysInMonth) {
                return const SizedBox.shrink();
              }
              return _buildDayCell(
                theme,
                DateTime(visibleMonth.year, visibleMonth.month, dayNumber),
              );
            },
          ),
          const SizedBox(height: 10),
          _buildLegend(theme),
        ],
      ),
    );
  }

  /// ‹ 2026년 11월 › 월 이동 헤더
  Widget _buildMonthHeader(ThemeData theme) {
    return Row(
      children: <Widget>[
        IconButton(
          onPressed: onPreviousMonth,
          tooltip: '이전 달',
          visualDensity: VisualDensity.compact,
          color: theme.colorScheme.onSurfaceVariant,
          icon: const Icon(Icons.chevron_left_rounded),
        ),
        Expanded(
          child: Column(
            children: <Widget>[
              Text(
                '${visibleMonth.year}년 ${visibleMonth.month}월',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '이 달 근무 $workedDayCount일',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        IconButton(
          onPressed: onNextMonth,
          tooltip: '다음 달',
          visualDensity: VisualDensity.compact,
          color: theme.colorScheme.onSurfaceVariant,
          icon: const Icon(Icons.chevron_right_rounded),
        ),
      ],
    );
  }

  /// 날짜 한 칸 — 오늘은 채운 원, 선택된 날은 테두리+배경, 기록은 아래 점으로
  Widget _buildDayCell(ThemeData theme, DateTime day) {
    final AttendanceRecord? record = recordOf(day);
    final DateTime today = dayOf(DateTime.now());
    final bool isToday = isSameDay(day, today);
    final bool isSelected = isSameDay(day, selectedDay);
    final bool isFuture = day.isAfter(today);
    final bool isSunday = day.weekday == DateTime.sunday;
    final bool isSaturday = day.weekday == DateTime.saturday;

    final Color numberColor = isToday
        ? Colors.white
        : isFuture
            ? theme.colorScheme.outline
            : isSunday
                ? _sundayColor
                : isSaturday
                    ? _saturdayColor
                    : theme.colorScheme.onSurface;

    final String statusLabel = record == null ? '출근 기록 없음' : '출근 완료';

    return Semantics(
      button: true,
      selected: isSelected,
      label: '${day.month}월 ${day.day}일, $statusLabel',
      child: InkWell(
        onTap: () => onSelectDay(day),
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 3),
          decoration: BoxDecoration(
            color: isSelected ? theme.colorScheme.primary.withAlpha(18) : null,
            borderRadius: BorderRadius.circular(14),
            border: isSelected
                ? Border.all(color: theme.colorScheme.primary, width: 1.6)
                : null,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Container(
                width: 24,
                height: 24,
                alignment: Alignment.center,
                decoration: isToday
                    ? BoxDecoration(
                        color: theme.colorScheme.primary,
                        shape: BoxShape.circle,
                      )
                    : null,
                child: Text(
                  '${day.day}',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: isToday || isSelected
                        ? FontWeight.w800
                        : FontWeight.w600,
                    color: numberColor,
                  ),
                ),
              ),
              const SizedBox(height: 3),
              _buildStatusDot(record),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusDot(AttendanceRecord? record) {
    if (record == null) {
      return const SizedBox(width: 5, height: 5);
    }
    return Container(
      width: 5,
      height: 5,
      decoration: const BoxDecoration(
        color: kAttendanceColor,
        shape: BoxShape.circle,
      ),
    );
  }

  Widget _buildLegend(ThemeData theme) {
    Widget item(Color color, String label) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: theme.textTheme.labelSmall
                ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        ],
      );
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        item(kAttendanceColor, '출근 완료'),
        const SizedBox(width: 13),
        item(theme.colorScheme.primary, '오늘'),
      ],
    );
  }
}

/// 달력에서 날짜를 눌렀을 때 시트에서 고를 수 있는 동작
enum _AttendanceAction { checkIn, cancel }

/// 선택한 날짜의 출근 등록 / 취소 바텀시트
///
/// 달력 아래에 상세 카드를 늘 붙여 두지 않고, 날짜를 누른 순간에만 띄웁니다.
/// 기록이 없는 날(오늘·지난 날)은 '출근 등록하기', 기록이 있는 날은
/// '출근 취소 (미출근으로 변경)' 를 고를 수 있고, 미래 날짜는 안내만 보여 줍니다.
class AttendanceDaySheet extends StatelessWidget {
  const AttendanceDaySheet({
    super.key,
    required this.day,
    this.record,
  });

  final DateTime day;
  final AttendanceRecord? record;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final DateTime today = dayOf(DateTime.now());
    final bool isToday = isSameDay(day, today);
    final bool isFuture = day.isAfter(today);
    final AttendanceRecord? record = this.record;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    friendlyDateLabel(day),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                StatusPill(
                  label: record == null ? '출근 전' : '출근 완료',
                  color: record == null
                      ? const Color(0xFF8A94A6)
                      : kAttendanceColor,
                  icon: record == null
                      ? Icons.schedule_rounded
                      : Icons.check_circle_rounded,
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (record != null) ...<Widget>[
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: <Widget>[
                    const Icon(
                      Icons.login_rounded,
                      size: 18,
                      color: kAttendanceColor,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '출근 시각',
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                    ),
                    const Spacer(),
                    Text(
                      formatTime(record.checkIn),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: () =>
                    Navigator.of(context).pop(_AttendanceAction.cancel),
                icon: const Icon(Icons.undo_rounded, size: 18),
                label: const Text('출근 취소 (미출근으로 변경)'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(50),
                  backgroundColor: theme.colorScheme.error,
                  foregroundColor: theme.colorScheme.onError,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Center(
                child: Text(
                  '취소하면 이 날짜가 미출근으로 바뀌고 달력·대시보드에 바로 반영됩니다.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontSize: 11.5,
                  ),
                ),
              ),
            ] else if (isFuture) ...<Widget>[
              const InfoLine(
                icon: Icons.event_busy_rounded,
                text: '아직 오지 않은 날짜입니다.\n출근은 오늘까지만 등록할 수 있습니다.',
              ),
            ] else ...<Widget>[
              Text(
                isToday
                    ? '오늘은 아직 출근 기록이 없습니다. 지금 출근을 등록할 수 있어요.'
                    : '이 날은 출근 기록이 없습니다. 빠진 출근을 지금 등록할 수 있어요.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: () =>
                    Navigator.of(context).pop(_AttendanceAction.checkIn),
                icon: const Icon(Icons.fingerprint, size: 20),
                label: Text(isToday ? '출근하기' : '출근 등록하기'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(50),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
              if (!isToday) ...<Widget>[
                const SizedBox(height: 10),
                InfoLine(
                  icon: Icons.info_outline_rounded,
                  text: '지난 날짜는 출근 시각 '
                      '${formatTime(day.add(kDefaultCheckInOffset))}으로 등록됩니다.',
                ),
              ],
            ],
            const SizedBox(height: 6),
            SizedBox(
              width: double.infinity,
              child: TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('닫기'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 출근 시각 블록
/// [onDark] 를 켜면 어두운 히어로 카드 위에서도 잘 보이는 색을 씁니다.
class _TimeBlock extends StatelessWidget {
  const _TimeBlock({
    required this.label,
    required this.time,
    required this.icon,
    required this.active,
    required this.color,
    this.onDark = false,
  });

  final String label;
  final String time;
  final IconData icon;
  final bool active;
  final Color color;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color activeColor = onDark ? Colors.white : color;
    final Color idleColor = onDark ? Colors.white38 : theme.colorScheme.outline;
    final Color labelColor =
        onDark ? Colors.white70 : theme.colorScheme.onSurfaceVariant;
    final Color timeColor = !active
        ? idleColor
        : onDark
            ? Colors.white
            : theme.colorScheme.onSurface;

    return Column(
      children: <Widget>[
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Icon(
              icon,
              size: 14,
              color: active ? activeColor : idleColor,
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: theme.textTheme.labelMedium?.copyWith(
                color: labelColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          time,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
            color: timeColor,
          ),
        ),
      ],
    );
  }
}

// -----------------------------------------------------------------------------
// [8] 직원 모드 ② — 현장 일지
// -----------------------------------------------------------------------------
//
//  첫 화면은 '진행 중인 현장' 리스트입니다. 현장 카드(현장명 · 주소 · 발주처 ·
//  배정 인원)를 누르면 그 현장의 일지 작성 화면(SiteLogEntryScreen)으로 들어가고,
//  상단 뒤로가기로 목록에 돌아옵니다. 현장은 들어갈 때 정해지므로 작성 화면에는
//  현장 선택 드롭다운이 없습니다.

class EmployeeLogTab extends StatelessWidget {
  const EmployeeLogTab({super.key});

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final AppState state = AppScope.of(context);
    final List<Project> projects = state.activeProjects;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: <Widget>[
        SectionHeader(
          title: '진행 중인 현장',
          subtitle: '현장을 누르면 그 현장의 일지를 쓸 수 있어요',
          trailing: StatusPill(
            label: '${projects.length}곳',
            color: theme.colorScheme.primary,
          ),
        ),
        const SizedBox(height: 12),
        if (projects.isEmpty)
          const EmptyState(
            icon: Icons.apartment_outlined,
            title: '진행 중인 현장이 없습니다',
            // 직원 화면에서는 관리자 모드로 갈 수 없으므로 사업자에게 요청할 일로 안내합니다.
            message: '사업자가 프로젝트에서 현장을 만들면 여기에 나타납니다.',
          ),
        for (final Project project in projects)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _ProjectLogCard(
              project: project,
              logCount: state.logCountForProject(project.id),
              todayLogCount: state.todayLogCountForProject(project.id),
              onTap: () => _openLogEntry(context, state, project),
            ),
          ),
        if (projects.isNotEmpty) ...<Widget>[
          const SizedBox(height: 6),
          Center(
            child: Text(
              '일지를 저장하면 관리자 대시보드에 바로 반영됩니다.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontSize: 11.5,
              ),
            ),
          ),
        ],
      ],
    );
  }

  /// 현장 카드 → 그 현장의 일지 작성 화면
  void _openLogEntry(BuildContext context, AppState state, Project project) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext routeContext) => SiteLogEntryScreen(
          state: state,
          projectId: project.id,
        ),
      ),
    );
  }
}

/// 현장 일지 목록의 현장 카드 — 현장명 · 주소 · 발주처 · 배정 인원을 보여 줍니다.
class _ProjectLogCard extends StatelessWidget {
  const _ProjectLogCard({
    required this.project,
    required this.logCount,
    required this.todayLogCount,
    required this.onTap,
  });

  final Project project;
  final int logCount;
  final int todayLogCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final int assigned = project.assignedEmployeeNames.length;

    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withAlpha(20),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  Icons.apartment_rounded,
                  size: 22,
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      project.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 4),
                    InfoLine(
                      icon: Icons.place_outlined,
                      text: project.address,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Icon(
                  Icons.chevron_right_rounded,
                  color: theme.colorScheme.outline,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: <Widget>[
              _MetaTag(icon: Icons.business_outlined, label: project.client),
              _MetaTag(
                icon: Icons.groups_2_outlined,
                label: assigned == 0 ? '배정 인원 없음' : '배정 $assigned명',
              ),
              _MetaTag(
                icon: Icons.description_outlined,
                label: '일지 $logCount건',
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              StatusPill(
                label: todayLogCount > 0 ? '오늘 일지 작성됨' : '오늘 일지 전',
                color: todayLogCount > 0
                    ? kAttendanceColor
                    : const Color(0xFF8A94A6),
                icon: todayLogCount > 0
                    ? Icons.check_circle_rounded
                    : Icons.schedule_rounded,
              ),
              const Spacer(),
              Text(
                '일지 쓰기',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(width: 2),
              Icon(
                Icons.arrow_forward_rounded,
                size: 15,
                color: theme.colorScheme.primary,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// 목록 카드의 작은 정보 태그 (발주처 · 배정 인원 · 일지 건수)
class _MetaTag extends StatelessWidget {
  const _MetaTag({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 13, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(width: 4),
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// 현장 하나의 일지 작성 화면 — 목록에서 현장을 눌러 들어옵니다.
/// 상단 뒤로가기로 현장 목록([EmployeeLogTab])으로 돌아갑니다.
/// 현장 일지 자재 입력에 쓰는 단위 목록.
/// 면적은 '㎡' 대신 'm' 로 적고, 기본값인 '개'를 맨 앞에 둡니다.
const List<String> kMaterialUnits = <String>[
  '개',
  '포',
  '장',
  'm',
  '톤',
  'kg',
  '롤',
  '대',
];

/// 새 자재를 입력할 때 처음 잡혀 있는 단위.
const String kDefaultMaterialUnit = '개';

/// 회사 직원 칩을 켜고 끌 때의 투입 인원.
///
/// · 칩을 켜면 이름이 등록된 인원보다 모자라지 않게 맞춥니다(칩 수만큼 늘어남).
/// · 칩을 끄면 1명 줄이고, 남은 이름 수 아래로는 내려가지 않습니다.
/// · 직접 늘려 둔 인원(이름 없는 인원)은 그대로 두므로 5명 중 한 명을 빼면 4명입니다.
/// · 최소 1명은 남깁니다.
int workerCountAfterToggle({
  required int current,
  required int namedCount,
  required bool selecting,
}) {
  int next = selecting
      ? (current < namedCount ? namedCount : current)
      : (current - 1);
  if (next < namedCount) next = namedCount;
  if (next < 1) next = 1;
  return next;
}

/// 일지를 목록에 넣습니다 — 같은 id 가 이미 있으면 그 자리를 새 내용으로 바꾸고,
/// 없으면 맨 뒤에 붙입니다.
///
/// 일지 저장은 Firestore 쓰기를 **기다린 뒤에** 목록을 맞춥니다. 그런데 실시간
/// 구독(daily_logs snapshots)은 쓰기가 기기에 적용되는 즉시(수십 ms) 그 일지를
/// 이미 목록에 넣어 두고, `set()` 의 Future 는 서버 응답 뒤(수백 ms)에 끝납니다.
/// 그래서 예전처럼 `logs.add(log)` 로 붙이면 **같은 일지가 두 줄**로 보였습니다
/// (서버가 확인해도 문서 내용이 그대로라 구독이 다시 불리지 않아, 다음 변경 전까지
/// 두 줄이 남았습니다). id 로 맞추면 어느 쪽이 먼저 와도 한 줄만 남습니다.
void upsertSiteLog(List<SiteLog> logs, SiteLog log) {
  final int index = logs.indexWhere((SiteLog item) => item.id == log.id);
  if (index >= 0) {
    logs[index] = log;
  } else {
    logs.add(log);
  }
}

/// 일지 삭제 확인 대화상자 — 실수로 누르지 않도록 한 번 더 물어봅니다.
/// '삭제' 를 고르면 true, '취소' 나 바깥을 누르면 false 입니다.
Future<bool> confirmSiteLogDelete(
  BuildContext context,
  SiteLog log, {
  String? projectName,
}) async {
  final ThemeData theme = Theme.of(context);
  final int photoCount = log.photos.length;
  final String heading = (projectName == null || projectName.isEmpty)
      ? formatKoreanDate(log.date)
      : '$projectName · ${formatKoreanDate(log.date)}';

  final bool? confirmed = await showDialog<bool>(
    context: context,
    builder: (BuildContext dialogContext) => AlertDialog(
      title: const Text('이 일지를 삭제할까요?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            heading,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '작성 ${log.author} · 인원 ${log.workerCount}명',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            photoCount > 0
                ? '현장 사진 $photoCount장도 함께 지워지고, 삭제한 일지는 되돌릴 수 없습니다.'
                : '삭제한 일지는 되돌릴 수 없습니다.',
            style: theme.textTheme.bodySmall?.copyWith(height: 1.45),
          ),
        ],
      ),
      actions: <Widget>[
        TextButton(
          key: const Key('site-log-delete-cancel'),
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text('취소'),
        ),
        FilledButton(
          key: const Key('site-log-delete-confirm'),
          style: FilledButton.styleFrom(
            backgroundColor: theme.colorScheme.error,
            foregroundColor: theme.colorScheme.onError,
          ),
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: const Text('삭제'),
        ),
      ],
    ),
  );
  return confirmed == true;
}

class SiteLogEntryScreen extends StatefulWidget {
  const SiteLogEntryScreen({
    super.key,
    required this.state,
    required this.projectId,
    this.existingLog,
  });

  /// AppScope 는 Navigator 위쪽에 있으므로, 목록에서 받은 상태를 그대로 넘겨받습니다.
  final AppState state;
  final String projectId;

  /// 수정할 기존 일지 — null 이면 새 일지 작성 화면입니다.
  final SiteLog? existingLog;

  /// 기존 일지를 고치고 있는지
  bool get isEditing => existingLog != null;

  @override
  State<SiteLogEntryScreen> createState() => _SiteLogEntryScreenState();
}

class _SiteLogEntryScreenState extends State<SiteLogEntryScreen> {
  // 일지 기본 정보 — 현장은 들어올 때 정해지고, 날짜만 고릅니다.
  DateTime _date = dayOf(DateTime.now());

  // 투입 인원
  int _workerCount = 1;
  final List<String> _workerNames = <String>[];
  final TextEditingController _workerNameController = TextEditingController();

  // 자재
  final TextEditingController _materialNameController = TextEditingController();
  final TextEditingController _quantityController = TextEditingController();
  String _unit = kDefaultMaterialUnit;
  final List<MaterialUsage> _materials = <MaterialUsage>[];
  static const List<String> _units = kMaterialUnits;

  // 사진
  final List<SitePhoto> _photos = <SitePhoto>[];
  int _photoSeed = 0;
  bool _pickingPhotos = false;
  bool _saving = false;

  /// 사진 업로드 진행률 (0~1). 업로드 중이 아니면 null.
  double? _uploadProgress;

  // 메모
  final TextEditingController _memoController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final SiteLog? editing = widget.existingLog;
    if (editing != null) {
      // 수정 — 기존 일지 값을 그대로 불러와 채웁니다.
      _date = dayOf(editing.date);
      _workerCount = editing.workerCount < 1 ? 1 : editing.workerCount;
      _workerNames.addAll(editing.workerNames);
      _materials.addAll(editing.materials);
      _photos.addAll(editing.photos);
      _photoSeed = editing.photos.length;
      _memoController.text = editing.memo;
      // 이름만 있고 인원수가 모자란 예전 일지도 이름 수에 맞춰 보여 줍니다.
      if (_workerCount < _workerNames.length) {
        _workerCount = _workerNames.length;
      }
      return;
    }
    // 들어온 현장의 배정 인원을 투입 인원 기본값으로 채웁니다.
    _applyAssignedWorkers(widget.state.projectById(widget.projectId));
  }

  @override
  void dispose() {
    _workerNameController.dispose();
    _materialNameController.dispose();
    _quantityController.dispose();
    _memoController.dispose();
    super.dispose();
  }

  void _showSnack(String message) {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    // 이전 안내가 남아 있으면 지우고 바로 새 안내를 보여 줍니다.
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  // ── 날짜 선택 ───────────────────────────────────────────────────────────────
  Future<void> _pickDate() async {
    final DateTime now = DateTime.now();
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(now.year - 1, now.month, now.day),
      lastDate: now.add(const Duration(days: 60)),
      helpText: '작업 날짜 선택',
    );
    if (picked == null) return;
    if (!mounted) return;
    setState(() => _date = dayOf(picked));
  }

  // ── 작업자 이름 추가 ────────────────────────────────────────────────────────
  void _addWorkerName() {
    final String name = _workerNameController.text.trim();
    if (name.isEmpty) return;
    setState(() {
      if (!_workerNames.contains(name)) {
        _workerNames.add(name);
      }
      _workerNameController.clear();
      // 이름을 등록하면 총 인원이 모자라지 않도록 자동 보정
      _workerCount = workerCountAfterToggle(
        current: _workerCount,
        namedCount: _workerNames.length,
        selecting: true,
      );
    });
  }

  // ── 작업자 선택 ───────────────────────────────────────────────────────────
  /// 회사 직원 칩을 눌렀을 때 —— 투입 인원에 넣거나 뺀다.
  /// 넣을 때는 이름 수만큼 늘리고, **뺄 때는 1명 줄여** 총 인원이 바로 따라갑니다.
  void _toggleWorker(String name) {
    setState(() {
      final bool selecting = !_workerNames.contains(name);
      if (selecting) {
        _workerNames.add(name);
      } else {
        _workerNames.remove(name);
      }
      _workerCount = workerCountAfterToggle(
        current: _workerCount,
        namedCount: _workerNames.length,
        selecting: selecting,
      );
    });
  }

  /// 프로젝트에 배정된 인원을 투입 인원 기본값으로 채웁니다.
  /// (배정 인원이 없는 현장이면 지금 입력을 그대로 둡니다)
  void _applyAssignedWorkers(Project? project) {
    final List<String> assigned =
        project?.assignedEmployeeNames ?? const <String>[];
    if (assigned.isEmpty) return;
    _workerNames
      ..clear()
      ..addAll(assigned);
    if (_workerCount < _workerNames.length) {
      _workerCount = _workerNames.length;
    }
  }

  // ── 자재 추가 ───────────────────────────────────────────────────────────────
  void _addMaterial() {
    final String name = _materialNameController.text.trim();
    final double? quantity = double.tryParse(
      _quantityController.text.trim().replaceAll(',', ''),
    );
    if (name.isEmpty || quantity == null || quantity <= 0) {
      _showSnack('자재명과 수량(숫자)을 입력해 주세요.');
      return;
    }
    setState(() {
      _materials.add(
        MaterialUsage(name: name, quantity: quantity, unit: _unit),
      );
      _materialNameController.clear();
      _quantityController.clear();
    });
  }

  // ── 현장 사진 추가 — 웹은 파일 선택, 모바일은 갤러리 ─────────────────────
  Future<void> _addPhotos() async {
    if (_pickingPhotos || _saving) return;
    setState(() => _pickingPhotos = true);
    try {
      final List<XFile> files = await PhotoPickerService.pickImages();
      if (files.isEmpty || !mounted) return;

      // 고른 사진은 여기서 바로 JPEG 로 다시 인코딩해 약 250KB 이하로 줄입니다.
      // (Firestore 문서 1개 = 1MB 제한을 사진 한 장씩 나눠 저장하므로 여유 확보)
      final List<SitePhoto> added = <SitePhoto>[];
      int skipped = 0;
      for (final XFile file in files) {
        try {
          final Uint8List raw = await file.readAsBytes();
          if (raw.isEmpty) {
            skipped++;
            continue;
          }
          final Uint8List jpeg = compressPhotoToJpeg(raw);
          if (jpeg.isEmpty) {
            skipped++;
            continue;
          }
          added.add(
            SitePhoto(
              id: widget.state.nextPhotoId(),
              caption: _photoCaption(file.name, _photos.length + added.length + 1),
              paletteIndex: _photoSeed++,
              bytes: jpeg,
            ),
          );
        } on PhotoCompressionException {
          skipped++;
        } catch (_) {
          skipped++;
        }
      }
      if (!mounted) return;
      if (added.isEmpty) {
        _showSnack('사진을 불러오지 못했습니다. JPG · PNG 사진으로 다시 시도해 주세요.');
        return;
      }
      setState(() => _photos.addAll(added));
      if (skipped > 0) {
        _showSnack('${files.length}장 중 $skipped장은 사진 형식이 맞지 않아 제외했습니다.');
      }
      // 첨부 결과는 썸네일과 "N장 첨부됨" 문구로 바로 보이므로
      // 하단 안내(저장 버튼을 가리는 스낵바)는 띄우지 않습니다.
      return;
    } catch (error) {
      if (!mounted) return;
      _showSnack('사진을 불러오지 못했습니다. 다시 시도해 주세요.');
    } finally {
      if (mounted) setState(() => _pickingPhotos = false);
    }
  }

  /// 사진 설명 — 파일 이름에서 확장자를 뗀 값, 없으면 "현장 사진 N"
  String _photoCaption(String fileName, int index) =>
      photoCaptionFromFileName(fileName, index);

  /// 첨부한 사진 미리보기 — 탭하면 크게 봅니다.
  void _showPhotoPreview(SitePhoto photo) {
    showSitePhotoViewer(context, photo);
  }

  // ── 일지 저장 (사진이 있으면 Firestore 사진 문서로 저장) ───────────────────
  Future<void> _saveLog(AppState state) async {
    if (_saving) return;
    final Project? project = state.projectById(widget.projectId);
    if (project == null) {
      _showSnack('현장 정보를 찾을 수 없습니다. 목록으로 돌아가 다시 선택해 주세요.');
      return;
    }

    final bool willUpload = state.isCloudSession &&
        _photos.any((SitePhoto p) =>
            p.bytes != null &&
            !(widget.existingLog?.photos ?? const <SitePhoto>[])
                .any((SitePhoto old) => old.id == p.id));
    setState(() {
      _saving = true;
      _uploadProgress = willUpload ? 0 : null;
    });

    try {
      final SiteLog? editing = widget.existingLog;
      if (editing != null) {
        // 수정 — 같은 일지 id 의 내용을 바꾸고 목록으로 돌아갑니다.
        await state.updateSiteLogWithPhotoUpload(
          existing: editing,
          date: _date,
          workerCount: _workerCount,
          workerNames: List<String>.from(_workerNames),
          materials: List<MaterialUsage>.from(_materials),
          photos: List<SitePhoto>.from(_photos),
          memo: _memoController.text.trim(),
          onUploadProgress: (double fraction) {
            if (!mounted) return;
            setState(() => _uploadProgress = fraction);
          },
        );
        if (!mounted) return;
        _showSnack('일지를 수정했습니다. 관리자 모드 대시보드에도 바로 반영됐어요.');
        Navigator.of(context).maybePop();
        return;
      }

      await state.addSiteLogWithPhotoUpload(
        projectId: project.id,
        date: _date,
        workerCount: _workerCount,
        workerNames: List<String>.from(_workerNames),
        materials: List<MaterialUsage>.from(_materials),
        photos: List<SitePhoto>.from(_photos),
        memo: _memoController.text.trim(),
        onUploadProgress: (double fraction) {
          if (!mounted) return;
          setState(() => _uploadProgress = fraction);
        },
      );

      if (!mounted) return;
      setState(() {
        // 현장과 날짜는 유지하고 내용만 비웁니다 (연속 작성 편의)
        _workerCount = 1;
        _workerNames.clear();
        _workerNameController.clear();
        _materials.clear();
        _materialNameController.clear();
        _quantityController.clear();
        _photos.clear();
        _photoSeed = 0;
        _memoController.clear();
        // 다음 일지를 위해 그 현장의 배정 인원을 다시 기본값으로
        _applyAssignedWorkers(project);
      });

      _showSnack('일지가 저장되었습니다. 관리자 모드 대시보드에 바로 반영됐어요.');
    } on CloudException catch (error) {
      // 권한 · 문서 크기 · 네트워크 오류 등 — 한국어 안내 문구 그대로 보여 줍니다.
      if (!mounted) return;
      _showSnack(error.message);
    } catch (error) {
      if (!mounted) return;
      _showSnack('일지 저장 중 문제가 생겼습니다. 잠시 후 다시 시도해 주세요.');
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
          _uploadProgress = null;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.state,
      builder: (BuildContext context, Widget? child) {
        final ThemeData theme = Theme.of(context);
        final AppState state = widget.state;
        final Project? project = state.projectById(widget.projectId);

        return Scaffold(
          appBar: AppBar(
            toolbarHeight: 64,
            leading: IconButton(
              onPressed: () => Navigator.of(context).maybePop(),
              tooltip: '현장 목록으로',
              icon: const Icon(Icons.arrow_back_rounded),
            ),
            titleSpacing: 0,
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Text(
                  project?.name ?? '현장 일지',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  widget.isEditing ? '현장 일지 수정' : '현장 일지 작성',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 0.2,
                  ),
                ),
              ],
            ),
          ),
          body: project == null
              ? ListView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                  children: const <Widget>[
                    EmptyState(
                      icon: Icons.apartment_outlined,
                      title: '현장을 찾을 수 없습니다',
                      message: '상단 뒤로가기로 목록에 돌아가 현장을 다시 선택해 주세요.',
                    ),
                  ],
                )
              : _buildForm(theme, state, project),
        );
      },
    );
  }

  Widget _buildForm(ThemeData theme, AppState state, Project project) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: <Widget>[
        // ── 현장 정보 + 작업 날짜 ─────────────────────────────────────────
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      project.name,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ProjectStatusPill(status: project.status),
                ],
              ),
              const SizedBox(height: 8),
              InfoLine(icon: Icons.place_outlined, text: project.address),
              const SizedBox(height: 4),
              InfoLine(
                icon: Icons.business_outlined,
                text: '발주처 ${project.client}',
              ),
              if (project.assignedEmployeeNames.isNotEmpty) ...<Widget>[
                const SizedBox(height: 4),
                InfoLine(
                  icon: Icons.groups_2_outlined,
                  text: '배정 인원 ${project.assignedEmployeeNames.length}명 · '
                      '${project.assignedEmployeeNames.join(', ')}',
                ),
              ],
              const Divider(height: 26),
              Text(
                '작업 날짜',
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 8),
              InkWell(
                onTap: _pickDate,
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: <Widget>[
                      Icon(
                        Icons.event_rounded,
                        size: 18,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          formatKoreanDate(_date),
                          style: theme.textTheme.bodyMedium
                              ?.copyWith(fontWeight: FontWeight.w600),
                        ),
                      ),
                      Icon(
                        Icons.edit_calendar_rounded,
                        size: 18,
                        color: theme.colorScheme.primary,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // ── 투입 인원 ─────────────────────────────────────────────────────
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              SectionHeader(
                title: '투입 인원',
                subtitle: '회사 직원을 눌러 넣고 빼고, 필요한 인원은 직접 추가하세요',
                trailing: StatusPill(
                  label: '총 $_workerCount명',
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: <Widget>[
                  _CircleStepButton(
                    icon: Icons.remove_rounded,
                    onPressed: (_workerCount > 1 &&
                            _workerCount > _workerNames.length)
                        ? () => setState(() => _workerCount--)
                        : null,
                  ),
                  const SizedBox(width: 14),
                  Text(
                    '$_workerCount',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(width: 2),
                  Text(
                    '명',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '이름 등록 ${_workerNames.length}명',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(width: 10),
                  _CircleStepButton(
                    icon: Icons.add_rounded,
                    onPressed: () => setState(() => _workerCount++),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                '회사 직원',
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  for (final Employee employee in state.employees)
                    _EmployeeSelectChip(
                      employee: employee,
                      selected: _workerNames.contains(employee.name),
                      working: state.checkedInToday(employee.name),
                      onTap: () => _toggleWorker(employee.name),
                    ),
                ],
              ),
              if (project.assignedEmployeeNames.isNotEmpty) ...<Widget>[
                const SizedBox(height: 4),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () => setState(
                        () => _applyAssignedWorkers(project)),
                    icon: const Icon(Icons.playlist_add_check_rounded, size: 18),
                    label: Text(
                      '배정 인원 '
                      '${project.assignedEmployeeNames.length}명 불러오기',
                    ),
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 10),
              Text(
                '직접 입력',
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: <Widget>[
                  Expanded(
                    child: TextField(
                      controller: _workerNameController,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _addWorkerName(),
                      decoration: const InputDecoration(
                        hintText: '목록에 없는 작업자 이름 (예: 외부 반장)',
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.tonal(
                    onPressed: _addWorkerName,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(64, 48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text('추가'),
                  ),
                ],
              ),
              if (_workerNames.any((String name) =>
                  !state.employees.any((Employee e) => e.name == name))) ...<Widget>[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    for (final String name in _workerNames.where(
                      (String name) =>
                          !state.employees.any((Employee e) => e.name == name),
                    ))
                      InputChip(
                        label: Text(name),
                        onDeleted: () => _toggleWorker(name),
                        deleteIcon: const Icon(Icons.close_rounded, size: 16),
                        backgroundColor:
                            theme.colorScheme.surfaceContainerHighest,
                        side: BorderSide.none,
                        labelStyle: theme.textTheme.labelMedium,
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),

        // ── 자재 사용내역 ─────────────────────────────────────────────────
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              SectionHeader(
                title: '자재 사용내역',
                subtitle: '자재명과 수량을 넣고 추가 버튼을 누르세요',
                trailing: _materials.isEmpty
                    ? null
                    : StatusPill(
                        label: '${_materials.length}건',
                        color: theme.colorScheme.primary,
                      ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _materialNameController,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  hintText: '자재명 (예: 시멘트)',
                  isDense: true,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: <Widget>[
                  Expanded(
                    child: TextField(
                      controller: _quantityController,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _addMaterial(),
                      decoration: const InputDecoration(
                        hintText: '수량 (예: 40)',
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    height: 48,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: _unit,
                        borderRadius: BorderRadius.circular(14),
                        items: _units
                            .map(
                              (String u) => DropdownMenuItem<String>(
                                value: u,
                                child:
                                    Text(u, style: theme.textTheme.bodyMedium),
                              ),
                            )
                            .toList(),
                        onChanged: (String? value) {
                          if (value == null) return;
                          setState(() => _unit = value);
                        },
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filledTonal(
                    onPressed: _addMaterial,
                    icon: const Icon(Icons.add_rounded),
                    tooltip: '자재 추가',
                    style: IconButton.styleFrom(
                      minimumSize: const Size(48, 48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ],
              ),
              if (_materials.isNotEmpty) ...<Widget>[
                const SizedBox(height: 6),
                for (int i = 0; i < _materials.length; i++) ...<Widget>[
                  const Divider(height: 18),
                  Row(
                    children: <Widget>[
                      Icon(
                        Icons.inventory_2_outlined,
                        size: 17,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _materials[i].label,
                          style: theme.textTheme.bodyMedium,
                        ),
                      ),
                      IconButton(
                        onPressed: () {
                          setState(() => _materials.removeAt(i));
                        },
                        icon: const Icon(Icons.close_rounded, size: 18),
                        visualDensity: VisualDensity.compact,
                        tooltip: '삭제',
                      ),
                    ],
                  ),
                ],
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),

        // ── 현장 사진 ─────────────────────────────────────────────────────
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              SectionHeader(
                title: '현장 사진',
                subtitle: _photos.isEmpty
                    ? '사진을 첨부하면 관리자도 바로 볼 수 있어요'
                    : '${_photos.length}장 첨부됨',
                trailing: _photos.isEmpty
                    ? null
                    : TextButton(
                        onPressed: _saving
                            ? null
                            : () => setState(() => _photos.clear()),
                        child: const Text('전체 삭제'),
                      ),
              ),
              if (_photos.isNotEmpty) ...<Widget>[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    for (final SitePhoto photo in _photos)
                      PhotoThumb(
                        photo: photo,
                        size: 96,
                        onTap: () => _showPhotoPreview(photo),
                        onDelete: _saving || _pickingPhotos
                            ? null
                            : () {
                                setState(() => _photos.remove(photo));
                              },
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  key: const Key('site-log-add-photo'),
                  onPressed: _saving || _pickingPhotos ? null : _addPhotos,
                  icon: _pickingPhotos
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.add_a_photo_outlined, size: 19),
                  label: Text(_pickingPhotos ? '사진 준비 중…' : '사진 추가'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    side: BorderSide(color: theme.colorScheme.outlineVariant),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '웹에서는 파일 선택 창, 휴대폰에서는 갤러리가 열립니다. 여러 장을 한 번에 고를 수 있고, '
                '고른 사진은 자동으로 JPEG·약 250KB 이하로 압축해 저장합니다.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontSize: 11.5,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // ── 작업 내용 · 특이사항 ──────────────────────────────────────────
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const SectionHeader(
                title: '작업 내용 · 특이사항',
                subtitle: '오늘 한 작업과 전달사항을 적어 주세요',
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('site-log-memo'),
                controller: _memoController,
                maxLines: 4,
                decoration: const InputDecoration(
                  hintText: '예: 오후 타설 예정, 자재 추가 반입 필요',
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // ── 저장 ──────────────────────────────────────────────────────────
        FilledButton.icon(
          key: const Key('site-log-save'),
          onPressed: _saving ? null : () => _saveLog(state),
          icon: _saving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Icon(
                  widget.isEditing
                      ? Icons.edit_note_rounded
                      : Icons.save_rounded,
                  size: 20,
                ),
          label: Text(
            _saving
                ? '저장 중…'
                : (widget.isEditing ? '수정 저장' : '일지 저장'),
          ),
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(54),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            textStyle:
                const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
        ),
        if (_saving && _uploadProgress != null) ...<Widget>[
          const SizedBox(height: 10),
          LinearProgressIndicator(
            value: _uploadProgress == 0 ? null : _uploadProgress,
            minHeight: 6,
            borderRadius: BorderRadius.circular(99),
          ),
          const SizedBox(height: 6),
          Center(
            child: Text(
              '사진 업로드 중 ${((_uploadProgress ?? 0) * 100).round()}%',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.w600,
                fontSize: 11.5,
              ),
            ),
          ),
        ],
        const SizedBox(height: 8),
        Center(
          child: Text(
            '저장하면 관리자 모드 대시보드에 즉시 반영됩니다.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontSize: 11.5,
            ),
          ),
        ),
        const SizedBox(height: 24),

        // ── 이 현장의 최근 일지 ────────────────────────────────────────────
        SectionHeader(
          title: '이 현장의 최근 일지',
          subtitle: '${formatDate(DateTime.now())} 기준 최근 3건',
          dense: true,
        ),
        const SizedBox(height: 10),
        ..._buildRecentLogs(context, state),
      ],
    );
  }

  /// 기존 일지 수정 — 같은 현장의 일지 작성 화면을 '수정' 모드로 엽니다.
  Future<void> _openEditLog(SiteLog log) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext routeContext) => SiteLogEntryScreen(
          state: widget.state,
          projectId: log.projectId,
          existingLog: log,
        ),
      ),
    );
  }

  /// 기존 일지 삭제 — 확인 대화상자를 거쳐 지웁니다.
  Future<void> _deleteLog(SiteLog log) async {
    final String projectName =
        widget.state.projectById(log.projectId)?.name ?? '현장';
    final bool confirmed =
        await confirmSiteLogDelete(context, log, projectName: projectName);
    if (!confirmed || !mounted) return;
    try {
      await widget.state.deleteSiteLog(log.id);
      if (!mounted) return;
      _showSnack('일지를 삭제했습니다.');
    } on CloudException catch (error) {
      if (!mounted) return;
      _showSnack(error.message);
    } catch (error) {
      if (!mounted) return;
      _showSnack('일지 삭제 중 문제가 생겼습니다. 잠시 후 다시 시도해 주세요.');
    }
  }

  List<Widget> _buildRecentLogs(BuildContext context, AppState state) {
    final ThemeData theme = Theme.of(context);
    final List<SiteLog> projectLogs = state.logs
        .where((SiteLog l) => l.projectId == widget.projectId)
        .toList()
      ..sort((SiteLog a, SiteLog b) {
        final int byDate = b.date.compareTo(a.date);
        return byDate != 0 ? byDate : b.createdAt.compareTo(a.createdAt);
      });

    if (projectLogs.isEmpty) {
      return <Widget>[
        const EmptyState(
          icon: Icons.note_alt_outlined,
          title: '아직 이 현장의 일지가 없습니다',
          message: '위에서 내용을 채우고 ‘일지 저장’을 누르면 이곳에 표시됩니다.',
        ),
      ];
    }

    return <Widget>[
      for (final SiteLog log in projectLogs.take(3))
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: AppCard(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: <Widget>[
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withAlpha(20),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.description_outlined,
                    size: 20,
                    color: theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        '${formatDate(log.date)} · ${log.author}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium
                            ?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '인원 ${log.workerCount}명 · '
                        '자재 ${log.materials.length}건 · 사진 ${log.photos.length}장',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          fontSize: 11.5,
                        ),
                      ),
                      if (log.memo.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 3),
                        Text(
                          log.memo,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                IconButton(
                  key: Key('site-log-edit-${log.id}'),
                  onPressed: _saving ? null : () => _openEditLog(log),
                  icon: const Icon(Icons.edit_outlined, size: 19),
                  tooltip: '일지 수정',
                  visualDensity: VisualDensity.compact,
                  style: IconButton.styleFrom(
                    foregroundColor: theme.colorScheme.primary,
                  ),
                ),
                IconButton(
                  key: Key('site-log-delete-${log.id}'),
                  onPressed: _saving ? null : () => _deleteLog(log),
                  icon: const Icon(Icons.delete_outline_rounded, size: 19),
                  tooltip: '일지 삭제',
                  visualDensity: VisualDensity.compact,
                  style: IconButton.styleFrom(
                    foregroundColor: theme.colorScheme.error,
                  ),
                ),
              ],
            ),
          ),
        ),
    ];
  }
}

/// 회사 직원 선택 칩 — 누르면 투입 인원에 들어가고, 다시 누르면 빠집니다.
/// 오늘 출근을 등록한 직원은 '출근' 점으로 구분합니다.
class _EmployeeSelectChip extends StatelessWidget {
  const _EmployeeSelectChip({
    required this.employee,
    required this.selected,
    required this.working,
    required this.onTap,
  });

  final Employee employee;
  final bool selected;
  final bool working;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return FilterChip(
      selected: selected,
      onSelected: (_) => onTap(),
      showCheckmark: true,
      checkmarkColor: theme.colorScheme.primary,
      selectedColor: theme.colorScheme.primary.withAlpha(24),
      backgroundColor: theme.colorScheme.surface,
      side: BorderSide(
        color: selected
            ? theme.colorScheme.primary
            : theme.colorScheme.outlineVariant,
      ),
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            employee.name,
            style: theme.textTheme.labelLarge?.copyWith(
              fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
            ),
          ),
          if (working) ...<Widget>[
            const SizedBox(width: 5),
            Container(
              width: 5,
              height: 5,
              decoration: const BoxDecoration(
                color: kAttendanceColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 3),
            const Text(
              '출근',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: kAttendanceColor,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// 원형 +/− 스텝 버튼
class _CircleStepButton extends StatelessWidget {
  const _CircleStepButton({required this.icon, required this.onPressed});

  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool enabled = onPressed != null;

    return Material(
      color: enabled
          ? theme.colorScheme.primary.withAlpha(20)
          : theme.colorScheme.surfaceContainerHighest,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onPressed,
        child: SizedBox(
          width: 40,
          height: 40,
          child: Icon(
            icon,
            size: 20,
            color: enabled
                ? theme.colorScheme.primary
                : theme.colorScheme.outline,
          ),
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// [9] 관리자 모드 ① — 대시보드
// -----------------------------------------------------------------------------

/// 대시보드 '일별 인원투입현황'의 프로젝트 카드 한 장.
/// (프로젝트 상세의 '일별 출근 인원' 집계를 그대로 가져와 프로젝트별로 모읍니다)
class _ProjectWorkforce {
  const _ProjectWorkforce({
    required this.project,
    required this.days,
  });

  final Project project;

  /// 그 프로젝트의 날짜별 투입 인원 (최신순)
  final List<DailyWorkforce> days;

  /// 가장 최근 날짜 (카드 정렬용)
  DateTime get latestDay => days.first.day;

  /// 일지가 기록된 날짜 수 — 카드의 '작업 N일'
  int get workDayCount => days.where((DailyWorkforce d) => d.hasLog).length;

  /// 일지에 기록된 날짜별 인원의 합(연인원) — 카드의 '총 N명'
  int get totalWorkerCount => totalWorkerCountOfDays(days);
}

/// 대시보드 '자재 사용내역'의 프로젝트 블록 한 개 —
/// 그 현장에서 쓴 자재를 품목별로 합산한 결과입니다.
class _ProjectMaterials {
  const _ProjectMaterials({
    required this.project,
    required this.summaries,
    required this.logCount,
  });

  final Project project;

  /// 품목(이름 + 단위)별 합계 — 처음 나온 순서
  final List<MaterialSummary> summaries;

  /// 자재가 적힌 일지 수
  final int logCount;
}

/// 날짜별 투입 인원의 합(연인원) — 대시보드 상단 `총 투입인원`·프로젝트 카드 `총 N명`
///
/// 일지에 기록된 날의 [DailyWorkforce.workerCount]만 더합니다. 같은 날 일지가 여러 건이어도
/// `dailyWorkforceForProject`가 그 날을 한 값으로 묶어 주므로 날짜 줄의 인원수와 정확히 맞습니다.
/// (아직 일지가 없는 오늘의 `배정 N명` 줄은 실제 투입 기록이 아니므로 빼고 셉니다)
int totalWorkerCountOfDays(Iterable<DailyWorkforce> days) => days
    .where((DailyWorkforce day) => day.hasLog)
    .fold<int>(0, (int sum, DailyWorkforce day) => sum + day.workerCount);

/// 일지가 기록된 날짜 수 — 대시보드 '작업 일수'
int workDayCountOfLogs(List<SiteLog> logs) =>
    logs.map((SiteLog log) => dayOf(log.date)).toSet().length;

/// 12.02 — 요약 카드의 짧은 날짜 표기
String shortDate(DateTime date) =>
    '${twoDigits(date.month)}.${twoDigits(date.day)}';

/// 품목별 자재 사용 합계 한 줄 (같은 이름·단위끼리 더합니다)
class MaterialSummary {
  const MaterialSummary({
    required this.name,
    required this.unit,
    required this.quantity,
  });

  final String name;
  final String unit;
  final double quantity;

  /// 68.0 → "68", 3.5 → "3.5"
  String get quantityText {
    if (quantity == quantity.roundToDouble()) {
      return quantity.toStringAsFixed(0);
    }
    return quantity.toStringAsFixed(1);
  }

  /// "시멘트 68포"
  String get label => '$name $quantityText$unit';
}

/// 자재 사용내역을 품목(이름 + 단위)별로 더해, 처음 나온 순서대로 돌려줍니다.
List<MaterialSummary> summarizeMaterials(List<SiteLog> logs) {
  final List<String> order = <String>[];
  final Map<String, double> totals = <String, double>{};
  final Map<String, MaterialUsage> first = <String, MaterialUsage>{};
  for (final SiteLog log in logs) {
    for (final MaterialUsage material in log.materials) {
      final String key = '${material.name}|${material.unit}';
      if (!totals.containsKey(key)) {
        order.add(key);
        totals[key] = 0;
        first[key] = material;
      }
      totals[key] = totals[key]! + material.quantity;
    }
  }
  return <MaterialSummary>[
    for (final String key in order)
      MaterialSummary(
        name: first[key]!.name,
        unit: first[key]!.unit,
        quantity: totals[key]!,
      ),
  ];
}

class AdminDashboardTab extends StatefulWidget {
  const AdminDashboardTab({super.key});

  @override
  State<AdminDashboardTab> createState() => _AdminDashboardTabState();
}

class _AdminDashboardTabState extends State<AdminDashboardTab> {
  /// null 이면 '전체'
  String? _filterProjectId;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final AppState state = AppScope.of(context);

    // 선택한 현장(전체면 모든 현장) 기준 일지 — 최신순
    final List<SiteLog> filtered = state.logs
        .where((SiteLog l) => _filterProjectId == null || l.projectId == _filterProjectId)
        .toList()
      ..sort((SiteLog a, SiteLog b) {
        final int byDate = b.date.compareTo(a.date);
        return byDate != 0 ? byDate : b.createdAt.compareTo(a.createdAt);
      });

    final List<Project> scopeProjects = _filterProjectId == null
        ? state.projects
        : <Project>[
            if (state.projectById(_filterProjectId!) != null)
              state.projectById(_filterProjectId!)!,
          ];

    // ── 일별 인원투입현황 (프로젝트별) ────────────────────────────────
    // 프로젝트마다 '일별 출근 인원'(프로젝트 상세와 같은 집계)을 모아
    // 카드 한 장 안에 그 프로젝트의 날짜별 인원을 보여 줍니다.
    final List<_ProjectWorkforce> workforceGroups = <_ProjectWorkforce>[];
    for (final Project project in scopeProjects) {
      final List<DailyWorkforce> days = state.dailyWorkforceForProject(project.id);
      if (days.isEmpty) continue;
      workforceGroups.add(
        _ProjectWorkforce(project: project, days: days),
      );
    }
    // 최근에 인원이 기록된 현장이 먼저 오도록 (같으면 원래 현장 순서)
    workforceGroups.sort((_ProjectWorkforce a, _ProjectWorkforce b) {
      final int byDay = b.latestDay.compareTo(a.latestDay);
      if (byDay != 0) return byDay;
      return scopeProjects.indexOf(a.project) - scopeProjects.indexOf(b.project);
    });

    // 일지가 기록된 날짜 (요약 숫자용 — 배정 인원만 있는 오늘은 빼고)
    final Set<DateTime> loggedWorkDays = <DateTime>{
      for (final _ProjectWorkforce group in workforceGroups)
        for (final DailyWorkforce day in group.days)
          if (day.hasLog) day.day,
    };

    // ── 상단 요약 ────────────────────────────────────────────────────────
    // 총 투입인원 = 프로젝트 카드의 `총 N명`을 모두 더한 값(연인원).
    // 카드와 같은 합계 함수를 써서 두 숫자가 항상 일치합니다.
    final int totalWorkers = workforceGroups.fold<int>(
      0,
      (int sum, _ProjectWorkforce group) => sum + group.totalWorkerCount,
    );
    final int workDayCount = workDayCountOfLogs(filtered);
    DateTime? firstWorkDay;
    DateTime? lastWorkDay;
    for (final SiteLog log in filtered) {
      final DateTime day = dayOf(log.date);
      if (firstWorkDay == null || day.isBefore(firstWorkDay)) firstWorkDay = day;
      if (lastWorkDay == null || day.isAfter(lastWorkDay)) lastWorkDay = day;
    }
    final String workDayCaption = firstWorkDay == null
        ? '아직 등록된 일지가 없습니다'
        : '${shortDate(firstWorkDay)} ~ ${shortDate(lastWorkDay!)} · 일지 ${filtered.length}건';

    // ── 자재 사용내역 (프로젝트별 합산) ─────────────────────────────────
    final List<_ProjectMaterials> materialGroups = <_ProjectMaterials>[];
    for (final Project project in scopeProjects) {
      final List<SiteLog> projectLogs =
          filtered.where((SiteLog l) => l.projectId == project.id).toList();
      final List<MaterialSummary> summaries = summarizeMaterials(projectLogs);
      if (summaries.isEmpty) continue;
      materialGroups.add(
        _ProjectMaterials(
          project: project,
          summaries: summaries,
          logCount:
              projectLogs.where((SiteLog l) => l.materials.isNotEmpty).length,
        ),
      );
    }
    final int materialItemCount = materialGroups.fold<int>(
      0,
      (int sum, _ProjectMaterials group) => sum + group.summaries.length,
    );

    // ── 현장 사진 ────────────────────────────────────────────────────────
    final Map<DateTime, List<SiteLog>> photoLogs = <DateTime, List<SiteLog>>{};
    for (final SiteLog log in filtered) {
      if (log.photos.isEmpty) continue;
      photoLogs.putIfAbsent(dayOf(log.date), () => <SiteLog>[]).add(log);
    }
    final List<DateTime> photoDays = photoLogs.keys.toList()
      ..sort((DateTime a, DateTime b) => b.compareTo(a));
    final int photoCount = filtered.fold<int>(
      0,
      (int sum, SiteLog log) => sum + log.photos.length,
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: <Widget>[
        // ── 우리 업체 · 업체 코드 (직원 가입에 필요한 코드를 늘 확인) ──────
        if (state.currentCompany != null) ...<Widget>[
          CompanyCodeCard(
            company: state.currentCompany!,
            // 사업자만 직원의 관리자 권한을 바꿀 수 있습니다.
            onManagePermissions: state.canManageAdminPermissions
                ? () => showEmployeePermissionSheet(context, state)
                : null,
          ),
          const SizedBox(height: 16),
        ],

        // ── 현장 선택 (전체 / 현장별) ─────────────────────────────────────
        SectionHeader(
          title: '현장 선택',
          subtitle: _filterProjectId == null
              ? '전체 현장을 한 번에 보고 있습니다'
              : '‘${state.projectById(_filterProjectId!)?.name ?? '선택한 현장'}’ 현장만 보고 있습니다',
          dense: true,
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 38,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  key: const Key('dashboard-filter-all'),
                  label: const Text('전체'),
                  selected: _filterProjectId == null,
                  onSelected: (_) => setState(() => _filterProjectId = null),
                ),
              ),
              for (final Project project in state.projects)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    key: Key('dashboard-filter-${project.id}'),
                    label: Text(project.name),
                    selected: _filterProjectId == project.id,
                    onSelected: (_) => setState(() => _filterProjectId = project.id),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // ── ① 상단 요약 — 총 인원 · 작업 일수 ────────────────────────────
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Expanded(
                child: _SummaryMetricCard(
                  key: const Key('dashboard-summary-workers'),
                  icon: Icons.groups_rounded,
                  tone: const Color(0xFF2C7BE5),
                  label: '총 투입인원',
                  value: '$totalWorkers',
                  unit: '명',
                  caption: '일자별 인원 합계 · 오늘 출근 ${state.todayCheckInCount}명',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _SummaryMetricCard(
                  key: const Key('dashboard-summary-days'),
                  icon: Icons.event_note_rounded,
                  tone: const Color(0xFF1E9E6A),
                  label: '작업 일수',
                  value: '$workDayCount',
                  unit: '일',
                  caption: workDayCaption,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),

        // 보조 지표 — 한 줄로 깔끔하게
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: <Widget>[
              Expanded(
                child: _MiniStat(
                  label: '진행 프로젝트',
                  value: '${state.activeProjectCount}건',
                ),
              ),
              _MiniStatDivider(color: theme.colorScheme.outlineVariant),
              Expanded(
                child: _MiniStat(
                  label: '등록 일지',
                  value: '${filtered.length}건',
                ),
              ),
              _MiniStatDivider(color: theme.colorScheme.outlineVariant),
              Expanded(
                child: _MiniStat(
                  label: '오늘 출근',
                  value: '${state.todayCheckInCount}명',
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),

        // ── ② 일별 인원투입현황 (프로젝트별) ──────────────────────────
        SectionHeader(
          title: '일별 인원투입현황',
          subtitle: '현장(프로젝트)별로 일별 투입 인원을 모았습니다 · 날짜를 누르면 그날 일지가 열립니다',
          dense: true,
          trailing: Text(
            '${workforceGroups.length}곳 · ${loggedWorkDays.length}일',
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(height: 10),
        if (workforceGroups.isEmpty)
          const EmptyState(
            icon: Icons.event_busy_outlined,
            title: '아직 인원투입 기록이 없습니다',
            message: '직원 모드의 [현장 일지] 탭에서 일지를 저장하면 현장별 일별 투입 인원이 이곳에 나타납니다.',
          )
        else
          for (final _ProjectWorkforce group in workforceGroups)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _DashboardProjectWorkforceCard(
                key: Key('dashboard-project-${group.project.id}'),
                group: group,
                onDayTap: (DateTime day) => _showDayLogs(
                  context,
                  state,
                  day,
                  filtered
                      .where((SiteLog l) =>
                          l.projectId == group.project.id &&
                          isSameDay(l.date, day))
                      .toList(),
                ),
              ),
            ),
        const SizedBox(height: 22),

        // ── ③ 자재 사용내역 (프로젝트별 합산) ──────────────────────────
        SectionHeader(
          title: '자재 사용내역',
          subtitle: '현장(프로젝트)별로 품목을 합산해 한 블록씩 보여 줍니다',
          dense: true,
          trailing: Text(
            '${materialGroups.length}곳 · 품목 ${materialItemCount}종',
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(height: 10),
        if (materialGroups.isEmpty)
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
            child: Text(
              '아직 자재 사용내역이 없습니다. 현장 일지에 자재를 추가하면 현장별 품목 합계가 이곳에 보입니다.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                height: 1.4,
              ),
            ),
          )
        else
          for (final _ProjectMaterials group in materialGroups)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _DashboardProjectMaterialCard(
                key: Key('dashboard-material-${group.project.id}'),
                group: group,
              ),
            ),
        const SizedBox(height: 22),

        // ── ④ 현장 사진 ──────────────────────────────────────────────────
        SectionHeader(
          title: '현장 사진',
          subtitle: '사진을 누르면 크게 볼 수 있습니다',
          dense: true,
          trailing: Text(
            '${photoCount}장',
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(height: 10),
        if (photoDays.isEmpty)
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
            child: Row(
              children: <Widget>[
                Icon(
                  Icons.photo_library_outlined,
                  size: 20,
                  color: theme.colorScheme.outline,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    '사진이 첨부된 일지가 없습니다. 현장 일지에 사진을 올리면 이곳에 모여 보입니다.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          )
        else
          for (final DateTime day in photoDays) ...<Widget>[
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: <Widget>[
                  Icon(
                    Icons.photo_camera_back_outlined,
                    size: 14,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      friendlyDateLabel(day),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '${photoLogs[day]!.fold<int>(0, (int sum, SiteLog log) => sum + log.photos.length)}장',
                    maxLines: 1,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                _photoDaySites(photoLogs[day]!, state),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontSize: 10.5,
                ),
              ),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                for (final SiteLog log in photoLogs[day]!)
                  for (final SitePhoto photo in log.photos)
                    PhotoThumb(
                      photo: photo,
                      size: 88,
                      radius: 14,
                      onTap: () => showSitePhotoViewer(context, photo),
                    ),
              ],
            ),
            const SizedBox(height: 14),
          ],

        const SizedBox(height: 8),

        // ── 오늘 직원별 출근 현황 ────────────────────────────────────────
        SectionHeader(
          title: '오늘 직원별 출근 현황',
          subtitle: '${state.todayCheckInCount}명 출근 · ${state.employees.length}명 중',
          dense: true,
        ),
        const SizedBox(height: 10),
        AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: Column(
            children: <Widget>[
              for (int i = 0; i < state.employees.length; i++) ...<Widget>[
                if (i > 0) const Divider(),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: _buildAttendanceTile(
                    context,
                    state,
                    state.employees[i],
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        Center(
          child: Text(
            state.isCloudSession
                ? 'Firebase(Firestore)에 저장된 우리 업체 데이터를 실시간으로 보여 줍니다.'
                : '데모 체험은 앱 메모리 안의 더미 데이터로 동작합니다. (Firebase에 저장되지 않습니다)',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.outline,
              fontSize: 11,
            ),
          ),
        ),
      ],
    );
  }

  /// 사진 섹션의 날짜 줄 아래 — 그날 사진이 찍힌 현장 이름
  String _photoDaySites(List<SiteLog> logs, AppState state) {
    final List<String> sites = <String>[];
    for (final SiteLog log in logs) {
      final String name = state.projectById(log.projectId)?.name ?? '현장';
      if (!sites.contains(name)) sites.add(name);
    }
    return sites.join(', ');
  }

  /// 날짜를 눌렀을 때 — 그날 일지가 하나면 상세를, 여러 건이면 목록을 보여 줍니다.
  void _showDayLogs(
    BuildContext context,
    AppState state,
    DateTime day,
    List<SiteLog> logs,
  ) {
    if (logs.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${formatDate(day)}에는 아직 등록된 일지가 없습니다.'),
        ),
      );
      return;
    }
    if (logs.length == 1) {
      _showLogDetail(context, state, logs.first);
      return;
    }

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (BuildContext sheetContext) {
        final ThemeData theme = Theme.of(sheetContext);
        final double maxHeight = MediaQuery.sizeOf(sheetContext).height * 0.86;

        return ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
            children: <Widget>[
              Text(
                friendlyDateLabel(day),
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '일지 ${logs.length}건 · 일지를 누르면 자세히 볼 수 있습니다.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 14),
              for (final SiteLog log in logs)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: LogFeedCard(
                    log: log,
                    project: state.projectById(log.projectId),
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      _showLogDetail(context, state, log);
                    },
                    onPhotoTap: (SitePhoto photo) =>
                        showSitePhotoViewer(context, photo),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  /// 오늘 직원별 출근 한 줄 — 현장명 없이 출근 시각과 상태만 보여 줍니다.
  Widget _buildAttendanceTile(
      BuildContext context, AppState state, Employee employee) {
    final ThemeData theme = Theme.of(context);
    final AttendanceRecord? record = state.todayRecordFor(employee.name);

    final String detail;
    final Widget chip;
    if (record == null) {
      detail = '오늘 출근 기록 없음';
      chip = const StatusPill(label: '미출근', color: Color(0xFF8A94A6));
    } else {
      detail = '출근 ${formatTime(record.checkIn)} 등록';
      chip = const StatusPill(
        label: '출근',
        color: kAttendanceColor,
        icon: Icons.check_circle_rounded,
      );
    }

    return Row(
      children: <Widget>[
        CircleAvatar(
          radius: 18,
          backgroundColor: record == null
              ? theme.colorScheme.surfaceContainerHighest
              : theme.colorScheme.primaryContainer,
          child: Text(
            employee.name.substring(0, 1),
            style: theme.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w800,
              color: record == null
                  ? theme.colorScheme.onSurfaceVariant
                  : theme.colorScheme.onPrimaryContainer,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                '${employee.name} · ${employee.role}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium
                    ?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 3),
              Text(
                detail,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontSize: 11.5,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        chip,
      ],
    );
  }

  /// 대시보드 일지 상세에서 '수정' — 그 현장의 일지 작성 화면을 수정 모드로 엽니다.
  void _openLogEdit(BuildContext context, AppState state, SiteLog log) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext routeContext) => SiteLogEntryScreen(
          state: state,
          projectId: log.projectId,
          existingLog: log,
        ),
      ),
    );
  }

  void _showLogDetail(BuildContext context, AppState state, SiteLog log) {
    final Project? project = state.projectById(log.projectId);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (BuildContext sheetContext) {
        final ThemeData theme = Theme.of(sheetContext);
        final double maxHeight = MediaQuery.sizeOf(sheetContext).height * 0.86;

        return ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        project?.name ?? '현장',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.4,
                        ),
                      ),
                    ),
                    if (project != null) ProjectStatusPill(status: project.status),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '${formatKoreanDate(log.date)} · 작성 ${log.author}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 18),

                // 요약 3칸
                Row(
                  children: <Widget>[
                    Expanded(
                      child: _DetailMetric(
                        label: '투입 인원',
                        value: '${log.workerCount}명',
                        icon: Icons.groups_rounded,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _DetailMetric(
                        label: '자재',
                        value: '${log.materials.length}건',
                        icon: Icons.inventory_2_outlined,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _DetailMetric(
                        label: '사진',
                        value: '${log.photos.length}장',
                        icon: Icons.photo_library_outlined,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                if (log.workerNames.isNotEmpty) ...<Widget>[
                  Text(
                    '작업자',
                    style: theme.textTheme.labelLarge
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: <Widget>[
                      for (final String name in log.workerNames)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(name, style: theme.textTheme.labelMedium),
                        ),
                    ],
                  ),
                  const SizedBox(height: 18),
                ],

                if (log.materials.isNotEmpty) ...<Widget>[
                  Text(
                    '자재 사용내역',
                    style: theme.textTheme.labelLarge
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  Column(
                    children: <Widget>[
                      for (final MaterialUsage material in log.materials) ...<Widget>[
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Row(
                            children: <Widget>[
                              Icon(
                                Icons.circle,
                                size: 6,
                                color: theme.colorScheme.primary,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  material.name,
                                  style: theme.textTheme.bodyMedium,
                                ),
                              ),
                              Text(
                                '${material.quantityText}${material.unit}',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Divider(height: 1),
                      ],
                    ],
                  ),
                  const SizedBox(height: 18),
                ],

                if (log.photos.isNotEmpty) ...<Widget>[
                  Text(
                    '현장 사진',
                    style: theme.textTheme.labelLarge
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: <Widget>[
                      for (final SitePhoto photo in log.photos)
                        PhotoThumb(
                          photo: photo,
                          size: 96,
                          onTap: () => showSitePhotoViewer(sheetContext, photo),
                        ),
                    ],
                  ),
                  const SizedBox(height: 18),
                ],

                if (log.memo.isNotEmpty) ...<Widget>[
                  Text(
                    '특이사항',
                    style: theme.textTheme.labelLarge
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      log.memo,
                      style: theme.textTheme.bodyMedium?.copyWith(height: 1.5),
                    ),
                  ),
                  const SizedBox(height: 18),
                ],

                // 일지 수정 · 삭제 — 잘못 쓴 일지를 여기서 바로 고치거나 지웁니다.
                Row(
                  children: <Widget>[
                    Expanded(
                      child: OutlinedButton.icon(
                        key: const Key('log-detail-edit'),
                        onPressed: () {
                          Navigator.of(sheetContext).pop();
                          _openLogEdit(context, state, log);
                        },
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        label: const Text('일지 수정'),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          side: BorderSide(
                            color: theme.colorScheme.outlineVariant,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        key: const Key('log-detail-delete'),
                        onPressed: () async {
                          final bool confirmed = await confirmSiteLogDelete(
                            sheetContext,
                            log,
                            projectName: project?.name,
                          );
                          if (!confirmed) return;
                          final ScaffoldMessengerState messenger =
                              ScaffoldMessenger.of(context);
                          try {
                            await state.deleteSiteLog(log.id);
                            if (!sheetContext.mounted) return;
                            Navigator.of(sheetContext).pop();
                            messenger.showSnackBar(
                              const SnackBar(content: Text('일지를 삭제했습니다.')),
                            );
                          } on CloudException catch (error) {
                            messenger.showSnackBar(
                              SnackBar(content: Text(error.message)),
                            );
                          } catch (error) {
                            messenger.showSnackBar(
                              const SnackBar(
                                content:
                                    Text('일지 삭제 중 문제가 생겼습니다. 잠시 후 다시 시도해 주세요.'),
                              ),
                            );
                          }
                        },
                        icon: const Icon(Icons.delete_outline_rounded, size: 18),
                        label: const Text('일지 삭제'),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                          foregroundColor: theme.colorScheme.error,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          side: BorderSide(
                            color: theme.colorScheme.error.withAlpha(90),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                SizedBox(
                  width: double.infinity,
                  child: FilledButton.tonal(
                    onPressed: () => Navigator.of(sheetContext).pop(),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text('닫기'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// 대시보드 상단 요약 카드 — '총 인원' · '작업 일수' 처럼 큰 숫자를 앞세웁니다.
class _SummaryMetricCard extends StatelessWidget {
  const _SummaryMetricCard({
    super.key,
    required this.icon,
    required this.tone,
    required this.label,
    required this.value,
    required this.unit,
    this.caption,
  });

  final IconData icon;
  final Color tone;
  final String label;
  final String value;
  final String unit;
  final String? caption;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return AppCard(
      padding: const EdgeInsets.fromLTRB(14, 13, 14, 13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: tone.withAlpha(28),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 16, color: tone),
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: <Widget>[
              Flexible(
                child: Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -1,
                  ),
                ),
              ),
              const SizedBox(width: 2),
              Text(
                unit,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            caption ?? '',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontSize: 10.5,
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }
}

/// 요약 카드 아래 보조 지표 한 칸
class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 1),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
            fontSize: 10,
          ),
        ),
      ],
    );
  }
}

/// 보조 지표 사이의 얇은 세로 구분선
class _MiniStatDivider extends StatelessWidget {
  const _MiniStatDivider({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 24,
      margin: const EdgeInsets.symmetric(horizontal: 10),
      color: color,
    );
  }
}

/// 대시보드 '일별 인원투입현황' 프로젝트 카드 —
/// 위에 프로젝트명 · 상태 · 요약(작업 일수 · 총 투입인원)을 두고,
/// 아래에 그 프로젝트의 날짜별 투입 인원을 한 줄씩 보여 줍니다.
class _DashboardProjectWorkforceCard extends StatelessWidget {
  const _DashboardProjectWorkforceCard({
    super.key,
    required this.group,
    required this.onDayTap,
  });

  final _ProjectWorkforce group;

  /// 날짜 줄을 누르면 그 프로젝트·그날의 일지를 엽니다.
  final ValueChanged<DateTime> onDayTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final DateTime today = dayOf(DateTime.now());

    return AppCard(
      padding: const EdgeInsets.fromLTRB(14, 13, 14, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          // ── 카드 상단 — 프로젝트명 · 상태 ────────────────────────────
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withAlpha(24),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.apartment_rounded,
                  size: 15,
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  group.project.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                    height: 1.25,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              ProjectStatusPill(status: group.project.status),
            ],
          ),
          const SizedBox(height: 6),
          // ── 요약 — 작업 일수 · 총 투입인원 ──────────────────────────
          Padding(
            padding: const EdgeInsets.only(left: 34),
            child: Text.rich(
              TextSpan(
                children: <InlineSpan>[
                  TextSpan(text: '작업 ${group.workDayCount}일 · '),
                  TextSpan(
                    text: '총 ${group.totalWorkerCount}명',
                    style: TextStyle(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 9),
          Divider(height: 1, color: theme.colorScheme.outlineVariant),
          // ── 일별 인원 — 이 프로젝트의 날짜별 한 줄 ───────────────────
          for (int i = 0; i < group.days.length; i++)
            _buildDayRow(group.days[i], i > 0, today),
        ],
      ),
    );
  }

  Widget _buildDayRow(DailyWorkforce day, bool showTopDivider, DateTime today) {
    return _ProjectDayRow(
      key: Key('dashboard-project-day-${group.project.id}-'
          '${day.day.year}-${day.day.month}-${day.day.day}'),
      workforce: day,
      isToday: isSameDay(day.day, today),
      showTopDivider: showTopDivider,
      onTap: () => onDayTap(day.day),
    );
  }
}

/// 프로젝트 카드 안의 하루 투입 인원 한 줄 —
/// `12월 2일 (수) [오늘]` … `8명` 날짜와 인원만 한 줄로 보여 줍니다.
/// (누가 나왔는지는 줄을 누르면 열리는 일지 상세에서 보입니다)
class _ProjectDayRow extends StatelessWidget {
  const _ProjectDayRow({
    super.key,
    required this.workforce,
    required this.isToday,
    required this.showTopDivider,
    required this.onTap,
  });

  final DailyWorkforce workforce;
  final bool isToday;
  final bool showTopDivider;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final DailyWorkforce day = workforce;

    return Column(
      children: <Widget>[
        if (showTopDivider)
          Divider(height: 1, color: theme.colorScheme.outlineVariant),
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 10),
            child: Row(
              children: <Widget>[
                Icon(
                  day.hasLog
                      ? Icons.event_note_rounded
                      : Icons.event_available_rounded,
                  size: 14,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Row(
                    children: <Widget>[
                      Flexible(
                        child: Text(
                          compactKoreanDate(day.day),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelMedium?.copyWith(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.2,
                          ),
                        ),
                      ),
                      if (isToday) ...<Widget>[
                        const SizedBox(width: 6),
                        const StatusPill(
                          label: '오늘',
                          color: kReflectedColor,
                          icon: Icons.today_rounded,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                _DayWorkerBadge(
                  count: day.workerCount,
                  isAssignedOnly: !day.hasLog,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// 날짜 줄 오른쪽의 인원 배지 — `8명` (일지가 없으면 `배정 8명`)
class _DayWorkerBadge extends StatelessWidget {
  const _DayWorkerBadge({required this.count, required this.isAssignedOnly});

  final int count;
  final bool isAssignedOnly;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: scheme.primary.withAlpha(isAssignedOnly ? 14 : 22),
        borderRadius: BorderRadius.circular(9),
      ),
      child: Text(
        isAssignedOnly ? '배정 $count명' : '$count명',
        maxLines: 1,
        style: theme.textTheme.labelMedium?.copyWith(
          color: scheme.primary,
          fontWeight: FontWeight.w800,
          fontSize: 12.5,
        ),
      ),
    );
  }
}

/// 품목별 자재 합계 칩 — '시멘트 68포'
class _MaterialTotalChip extends StatelessWidget {
  const _MaterialTotalChip({required this.summary});

  final MaterialSummary summary;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: theme.colorScheme.primary.withAlpha(18),
        borderRadius: BorderRadius.circular(9),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(
            Icons.inventory_2_outlined,
            size: 12,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(width: 4),
          Text(
            summary.name,
            style: theme.textTheme.labelSmall?.copyWith(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(width: 4),
          Text(
            '${summary.quantityText}${summary.unit}',
            style: theme.textTheme.labelSmall?.copyWith(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: theme.colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}

/// 대시보드 '자재 사용내역' 프로젝트 블록 —
/// 한 현장에서 쓴 자재를 품목별로 합산해 한 카드에 모아 보여 줍니다.
class _DashboardProjectMaterialCard extends StatelessWidget {
  const _DashboardProjectMaterialCard({super.key, required this.group});

  final _ProjectMaterials group;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return AppCard(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                Icons.inventory_2_outlined,
                size: 15,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  group.project.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                '품목 ${group.summaries.length}종',
                maxLines: 1,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.primary,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: <Widget>[
              for (final MaterialSummary summary in group.summaries)
                _MaterialTotalChip(summary: summary),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '일지 ${group.logCount}건에서 사용',
            maxLines: 1,
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.outline,
              fontSize: 10.5,
            ),
          ),
        ],
      ),
    );
  }
}

/// 현장 사진 크게 보기 — 어느 화면에서든 같은 다이얼로그를 씁니다.
/// (사진이 있으면 실제 사진, 없으면 샘플 카드가 보입니다)
void showSitePhotoViewer(BuildContext context, SitePhoto photo) {
  showDialog<void>(
    context: context,
    builder: (BuildContext dialogContext) {
      final ThemeData theme = Theme.of(dialogContext);
      return Dialog(
        insetPadding: const EdgeInsets.all(20),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 420),
                child: AspectRatio(
                  aspectRatio: 4 / 3,
                  child: InteractiveViewer(
                    minScale: 1,
                    maxScale: 4,
                    child: PhotoThumb(
                      photo: photo,
                      size: double.infinity,
                      radius: 14,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                photo.caption.isEmpty ? '현장 사진' : photo.caption,
                style: theme.textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Text(
                photo.hasImage
                    ? '사진을 두 손가락으로 벌리면 크게 볼 수 있습니다.'
                    : '샘플 사진입니다. 현장 일지에 실제 사진을 첨부하면 그 사진이 표시됩니다.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text('닫기'),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

/// 대시보드 피드의 일지 카드
class LogFeedCard extends StatelessWidget {
  const LogFeedCard({
    super.key,
    required this.log,
    required this.project,
    required this.onTap,
    this.onPhotoTap,
  });

  final SiteLog log;
  final Project? project;
  final VoidCallback onTap;

  /// 사진 썸네일을 눌렀을 때 — 크게 보기
  final void Function(SitePhoto photo)? onPhotoTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  project?.name ?? '현장',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              if (project != null) ProjectStatusPill(status: project!.status),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              CircleAvatar(
                radius: 11,
                backgroundColor: theme.colorScheme.primaryContainer,
                child: Text(
                  log.author.substring(0, 1),
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: theme.colorScheme.onPrimaryContainer,
                  ),
                ),
              ),
              const SizedBox(width: 7),
              Text(
                log.author,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Expanded(
                child: Text(
                  '  ·  투입 ${log.workerCount}명  ·  사진 ${log.photos.length}장',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontSize: 11.5,
                  ),
                ),
              ),
            ],
          ),
          if (log.materials.isNotEmpty) ...<Widget>[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: <Widget>[
                for (final MaterialUsage material in log.materials)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      material.label,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                        fontSize: 10.5,
                      ),
                    ),
                  ),
              ],
            ),
          ],
          if (log.photos.isNotEmpty) ...<Widget>[
            const SizedBox(height: 12),
            SizedBox(
              height: 64,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: log.photos.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (BuildContext context, int index) => PhotoThumb(
                  photo: log.photos[index],
                  size: 64,
                  radius: 12,
                  onTap: onPhotoTap == null
                      ? null
                      : () => onPhotoTap!(log.photos[index]),
                ),
              ),
            ),
          ],
          if (log.memo.isNotEmpty) ...<Widget>[
            const SizedBox(height: 10),
            Text(
              log.memo,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                height: 1.4,
              ),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              Text(
                '자세히 보기',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                size: 16,
                color: theme.colorScheme.primary,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// 프로젝트 상태 배지
class ProjectStatusPill extends StatelessWidget {
  const ProjectStatusPill({super.key, required this.status});

  final ProjectStatus status;

  @override
  Widget build(BuildContext context) {
    return StatusPill(
      label: status.label,
      color: status == ProjectStatus.active
          ? const Color(0xFF1E9E6A)
          : const Color(0xFF7A8494),
      icon: status == ProjectStatus.active
          ? Icons.play_circle_fill_rounded
          : Icons.check_circle_rounded,
    );
  }
}

/// 상세 바텀시트의 요약 지표
class _DetailMetric extends StatelessWidget {
  const _DetailMetric({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, size: 16, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(height: 8),
          Text(
            value,
            style: theme.textTheme.titleSmall
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontSize: 10.5,
            ),
          ),
        ],
      ),
    );
  }
}

/// 프로젝트 상세 상단의 시작일 줄 — 총 인원 지표 옆에서 시작 날짜를 보여 주고
/// [변경]으로 바로 고칠 수 있습니다.
class _ProjectStartBanner extends StatelessWidget {
  const _ProjectStartBanner({required this.startDate, required this.onEdit});

  final DateTime startDate;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
      decoration: BoxDecoration(
        color: scheme.primary.withAlpha(14),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: scheme.primary.withAlpha(38)),
      ),
      child: Row(
        children: <Widget>[
          Icon(Icons.flag_rounded, size: 18, color: scheme.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  '시작일',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    fontSize: 10.5,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  '${formatDate(startDate)} (${_kWeekdays[startDate.weekday - 1]})',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                    color: scheme.onSurface,
                  ),
                ),
              ],
            ),
          ),
          TextButton.icon(
            onPressed: onEdit,
            icon: const Icon(Icons.edit_calendar_rounded, size: 16),
            label: const Text('변경'),
            style: TextButton.styleFrom(
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 8),
            ),
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// [10] 관리자 모드 ② — 직원 출근 (직원별 월별 출근일수)
// -----------------------------------------------------------------------------

/// 직원 한 명의 그 달 출근 요약 — 리스트 한 줄에 필요한 값만 모아 둡니다.
class _MonthlyAttendanceRow {
  const _MonthlyAttendanceRow({
    required this.name,
    required this.role,
    required this.workedDays,
    required this.checkedInToday,
    required this.lastWorkedDay,
  });

  final String name;
  final String role;

  /// 그 달 출근일수
  final int workedDays;

  /// 오늘 출근을 등록했는지 (이번 달을 볼 때만 배지로 표시)
  final bool checkedInToday;

  /// 그 달 마지막 출근 날짜 (기록이 없으면 null)
  final DateTime? lastWorkedDay;
}

/// 관리자 모드 '직원 출근' 탭 — 직원별 월별 출근일수를 리스트로 확인합니다.
///
/// · 상단 `‹ 2026년 12월 ›` — 이전/다음 달 이동 + 그 달 요약(직원 수 · 평균 출근일 · 총 출근일)
/// · 직원별 리스트 — 이름 · (이번 달이면) 오늘 출근 배지 · 그 달 출근일수
/// · 직원 카드를 누르면 그 달 출근 날짜 목록 바텀시트
///
/// 출근 기록은 AppState 한 곳에만 있으므로, 직원 모드에서 출근을 등록하거나
/// 취소하면 notifyListeners() 로 이 화면도 즉시 다시 그려집니다.
class AdminAttendanceTab extends StatefulWidget {
  const AdminAttendanceTab({super.key});

  @override
  State<AdminAttendanceTab> createState() => _AdminAttendanceTabState();
}

class _AdminAttendanceTabState extends State<AdminAttendanceTab> {
  /// 리스트에 보여줄 달 — 항상 1일로 맞춰 둡니다.
  late DateTime _visibleMonth;

  @override
  void initState() {
    super.initState();
    _visibleMonth = _monthOf(DateTime.now());
  }

  DateTime _monthOf(DateTime date) => DateTime(date.year, date.month, 1);

  /// 지금 보고 있는 달이 이번 달인지 (다음 달 이동 막기 · 오늘 배지 표시 기준)
  bool get _isCurrentMonth => isSameMonth(_visibleMonth, DateTime.now());

  void _moveMonth(int offset) {
    setState(() {
      _visibleMonth =
          DateTime(_visibleMonth.year, _visibleMonth.month + offset, 1);
    });
  }

  void _backToThisMonth() {
    setState(() => _visibleMonth = _monthOf(DateTime.now()));
  }

  /// 그 달의 평일 수 — 이번 달이면 오늘까지만, 지난 달은 그 달 전체를 셉니다.
  /// (아직 오지 않은 달은 0일)
  int _weekdayCountOfMonth(DateTime month) {
    final DateTime first = DateTime(month.year, month.month, 1);
    final DateTime last = DateTime(month.year, month.month + 1, 0);
    final DateTime today = dayOf(DateTime.now());
    final DateTime end = last.isAfter(today) ? today : last;
    if (end.isBefore(first)) return 0;
    int count = 0;
    for (int dayNumber = 1; dayNumber <= end.day; dayNumber++) {
      final int weekday = DateTime(month.year, month.month, dayNumber).weekday;
      if (weekday != DateTime.saturday && weekday != DateTime.sunday) count++;
    }
    return count;
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final AppState state = AppScope.of(context);

    // 직원 명단 + 그 달 출근일수 — 출근이 많은 사람이 위로 오도록 정렬합니다.
    final List<_MonthlyAttendanceRow> rows = <_MonthlyAttendanceRow>[
      for (final String name in state.employeeNamesForMonth(_visibleMonth))
        _MonthlyAttendanceRow(
          name: name,
          role: state.roleOf(name),
          workedDays: state.workedDayCountInMonth(name, _visibleMonth),
          checkedInToday: state.checkedInToday(name),
          lastWorkedDay: state.lastWorkedDayInMonth(name, _visibleMonth),
        ),
    ]..sort((_MonthlyAttendanceRow a, _MonthlyAttendanceRow b) {
        final int byDays = b.workedDays.compareTo(a.workedDays);
        return byDays != 0 ? byDays : a.name.compareTo(b.name);
      });

    final int totalDays = rows.fold<int>(
      0,
      (int sum, _MonthlyAttendanceRow row) => sum + row.workedDays,
    );
    final double averageDays = rows.isEmpty ? 0 : totalDays / rows.length;
    final int weekdayCount = _weekdayCountOfMonth(_visibleMonth);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: <Widget>[
        _buildMonthBar(theme, weekdayCount),
        const SizedBox(height: 12),

        // ── 그 달 요약 ────────────────────────────────────────────────
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              child: KpiCard(
                icon: Icons.groups_rounded,
                label: '직원',
                value: '${rows.length}',
                unit: '명',
                tone: kSeedColor,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: KpiCard(
                icon: Icons.event_available_rounded,
                label: '평균 출근일',
                value: averageDays.toStringAsFixed(1),
                unit: '일',
                tone: kAttendanceColor,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: KpiCard(
                icon: Icons.summarize_rounded,
                label: '총 출근일',
                value: '$totalDays',
                unit: '일',
                tone: const Color(0xFFD98A1C),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),

        // ── 직원별 리스트 ───────────────────────────────────────────
        SectionHeader(
          title: '직원별 출근일수',
          subtitle: '출근일수 많은 순 · 카드를 누르면 출근 날짜를 봅니다',
          dense: true,
          trailing: Text(
            '${_visibleMonth.month}월',
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(height: 10),
        if (rows.isEmpty)
          EmptyState(
            icon: Icons.how_to_reg_outlined,
            title: '직원이 없습니다',
            message: '회사 직원 명단이 비어 있어 ${_visibleMonth.month}월 출근일수를 보여 줄 수 없습니다.',
          )
        else
          for (final _MonthlyAttendanceRow row in rows)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _buildEmployeeCard(theme, state, row, weekdayCount),
            ),
        const SizedBox(height: 6),
        Center(
          child: Text(
            '직원 모드 [출근 체크]에서 출근을 등록하거나 취소하면 이 출근일수에 바로 반영됩니다.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.outline,
              fontSize: 11,
            ),
          ),
        ),
      ],
    );
  }

  /// `‹ 2026년 12월 ›` 월 선택 바 — 이번 달에서는 '다음 달'을 막습니다.
  Widget _buildMonthBar(ThemeData theme, int weekdayCount) {
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      child: Row(
        children: <Widget>[
          IconButton(
            onPressed: () => _moveMonth(-1),
            tooltip: '이전 달',
            color: theme.colorScheme.onSurfaceVariant,
            icon: const Icon(Icons.chevron_left_rounded),
          ),
          Expanded(
            child: Column(
              children: <Widget>[
                Text(
                  '${_visibleMonth.year}년 ${_visibleMonth.month}월',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _isCurrentMonth
                      ? '이번 달 · 평일 $weekdayCount일'
                      : '평일 $weekdayCount일',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          if (!_isCurrentMonth)
            IconButton(
              onPressed: _backToThisMonth,
              tooltip: '이번 달로',
              visualDensity: VisualDensity.compact,
              color: theme.colorScheme.primary,
              icon: const Icon(Icons.today_rounded, size: 20),
            ),
          IconButton(
            onPressed: _isCurrentMonth ? null : () => _moveMonth(1),
            tooltip: '다음 달',
            color: theme.colorScheme.onSurfaceVariant,
            icon: const Icon(Icons.chevron_right_rounded),
          ),
        ],
      ),
    );
  }

  /// 직원 한 줄 — 이름 · (이번 달이면) 오늘 출근 배지 · 그 달 출근일수(오른쪽 큰 숫자)
  Widget _buildEmployeeCard(
    ThemeData theme,
    AppState state,
    _MonthlyAttendanceRow row,
    int weekdayCount,
  ) {
    final bool hasRecord = row.workedDays > 0;
    final double ratio = weekdayCount == 0
        ? 0
        : (row.workedDays / weekdayCount).clamp(0.0, 1.0).toDouble();
    final DateTime? last = row.lastWorkedDay;
    final String recentText = last == null
        ? '이 달 출근 기록 없음'
        : '최근 출근 ${last.month}.${last.day} (${_kWeekdays[last.weekday - 1]})';

    return AppCard(
      padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
      onTap: () => _showEmployeeMonthSheet(theme, state, row, weekdayCount),
      child: Row(
        children: <Widget>[
          CircleAvatar(
            radius: 19,
            backgroundColor: hasRecord
                ? theme.colorScheme.primaryContainer
                : theme.colorScheme.surfaceContainerHighest,
            child: Text(
              row.name.substring(0, 1),
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w800,
                color: hasRecord
                    ? theme.colorScheme.onPrimaryContainer
                    : theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Flexible(
                      child: Text(
                        row.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        row.role,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: <Widget>[
                    if (_isCurrentMonth) ...<Widget>[
                      StatusPill(
                        label: row.checkedInToday ? '오늘 출근' : '오늘 미출근',
                        color: row.checkedInToday
                            ? kAttendanceColor
                            : const Color(0xFF8A94A6),
                        icon: row.checkedInToday
                            ? Icons.check_circle_rounded
                            : Icons.schedule_rounded,
                      ),
                      const SizedBox(width: 8),
                    ],
                    Expanded(
                      child: Text(
                        recentText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 220),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: ratio,
                        minHeight: 5,
                        backgroundColor:
                            theme.colorScheme.surfaceContainerHighest,
                        color: kAttendanceColor,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Text.rich(
                TextSpan(
                  children: <InlineSpan>[
                    TextSpan(
                      text: '${row.workedDays}',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.8,
                        color:
                            hasRecord ? kAttendanceColor : theme.colorScheme.outline,
                      ),
                    ),
                    TextSpan(
                      text: '일',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '출근일수',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontSize: 10.5,
                ),
              ),
            ],
          ),
          Icon(
            Icons.chevron_right_rounded,
            size: 18,
            color: theme.colorScheme.outline,
          ),
        ],
      ),
    );
  }

  /// 직원의 그 달 출근 날짜 목록 바텀시트
  void _showEmployeeMonthSheet(
    ThemeData theme,
    AppState state,
    _MonthlyAttendanceRow row,
    int weekdayCount,
  ) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (BuildContext sheetContext) {
        final ThemeData sheetTheme = Theme.of(sheetContext);
        final List<DateTime> days =
            state.workedDaysInMonth(row.name, _visibleMonth);
        final double ratio = weekdayCount == 0
            ? 0
            : (days.length / weekdayCount).clamp(0.0, 1.0).toDouble();
        final double maxHeight =
            MediaQuery.sizeOf(sheetContext).height * 0.82;

        return ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  '${row.name} · ${_visibleMonth.month}월 출근',
                  style: sheetTheme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${_visibleMonth.year}년 ${_visibleMonth.month}월 · ${row.role}',
                  style: sheetTheme.textTheme.bodySmall?.copyWith(
                    color: sheetTheme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: _DetailMetric(
                        label: '출근일수',
                        value: '${days.length}일',
                        icon: Icons.how_to_reg_rounded,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _DetailMetric(
                        label: '이 달 평일',
                        value: '$weekdayCount일',
                        icon: Icons.calendar_month_rounded,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _DetailMetric(
                        label: '출근율',
                        value: '${(ratio * 100).round()}%',
                        icon: Icons.percent_rounded,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: ratio,
                    minHeight: 6,
                    backgroundColor:
                        sheetTheme.colorScheme.surfaceContainerHighest,
                    color: kAttendanceColor,
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  '출근 날짜',
                  style: sheetTheme.textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                if (days.isEmpty)
                  const InfoLine(
                    icon: Icons.event_busy_rounded,
                    text: '이 달에는 출근 기록이 없습니다.',
                  )
                else
                  AppCard(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                    child: Column(
                      children: <Widget>[
                        for (int i = 0; i < days.length; i++) ...<Widget>[
                          if (i > 0) const Divider(),
                          _buildWorkedDayRow(
                              sheetTheme, state, row.name, days[i]),
                        ],
                      ],
                    ),
                  ),
                const SizedBox(height: 16),
                InfoLine(
                  icon: Icons.sync_rounded,
                  text: '직원 모드 [출근 체크] 달력에서 출근을 등록하거나 취소하면 '
                      '이 목록과 출근일수에 바로 반영됩니다.',
                ),
                const SizedBox(height: 6),
                SizedBox(
                  width: double.infinity,
                  child: TextButton(
                    onPressed: () => Navigator.of(sheetContext).pop(),
                    child: const Text('닫기'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// 출근한 하루 — 날짜 · 요일 · 출근 시각
  Widget _buildWorkedDayRow(
    ThemeData theme,
    AppState state,
    String name,
    DateTime day,
  ) {
    final AttendanceRecord? record = state.recordForDay(name, day);
    final bool isSunday = day.weekday == DateTime.sunday;
    final bool isSaturday = day.weekday == DateTime.saturday;
    final Color dayColor = isSunday
        ? const Color(0xFFD64545)
        : isSaturday
            ? const Color(0xFF2C7BE5)
            : theme.colorScheme.onSurface;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: <Widget>[
          SizedBox(
            width: 30,
            child: Text(
              twoDigits(day.day),
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: dayColor,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              '${day.month}월 ${day.day}일 (${_kWeekdays[day.weekday - 1]})',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          if (record != null)
            Text(
              formatTime(record.checkIn),
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// [11] 관리자 모드 ③ — 프로젝트 관리
// -----------------------------------------------------------------------------

class AdminProjectsTab extends StatelessWidget {
  const AdminProjectsTab({super.key});

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final AppState state = AppScope.of(context);

    final List<Project> active = state.projects.where((Project p) => p.isActive).toList();
    final List<Project> completed =
        state.projects.where((Project p) => !p.isActive).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: <Widget>[
        SectionHeader(
          title: '프로젝트 목록',
          subtitle: '현장 ${state.projects.length}곳 · 진행중 ${active.length}곳',
          trailing: StatusPill(
            label: '진행중 ${active.length}',
            color: const Color(0xFF1E9E6A),
          ),
        ),
        const SizedBox(height: 12),

        if (active.isEmpty && completed.isEmpty)
          const EmptyState(
            icon: Icons.apartment_outlined,
            title: '등록된 프로젝트가 없습니다',
            message: '오른쪽 아래 [+ 프로젝트 생성] 버튼으로 첫 현장을 추가해 보세요.',
          ),

        if (active.isNotEmpty) ...<Widget>[
          for (final Project project in active)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _ProjectCard(project: project),
            ),
        ],

        if (completed.isNotEmpty) ...<Widget>[
          const SizedBox(height: 14),
          SectionHeader(
            title: '완료된 현장',
            subtitle: '${completed.length}곳',
            dense: true,
          ),
          const SizedBox(height: 10),
          for (final Project project in completed)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _ProjectCard(project: project),
            ),
        ],

        const SizedBox(height: 16),
        Text(
          '카드를 누르면 현장 상세를 볼 수 있고, 아래 버튼으로 진행 상태를 바꿀 수 있습니다.',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.outline,
            fontSize: 11,
          ),
        ),
      ],
    );
  }
}

class _ProjectCard extends StatelessWidget {
  const _ProjectCard({required this.project});

  final Project project;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final AppState state = AppScope.of(context);
    final int logCount = state.logCountForProject(project.id);
    final int assignedCount = project.assignedEmployeeNames.length;

    return AppCard(
      padding: const EdgeInsets.all(16),
      onTap: () => _showProjectSheet(context, state),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  project.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                    color: project.isActive
                        ? theme.colorScheme.onSurface
                        : theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ProjectStatusPill(status: project.status),
            ],
          ),
          const SizedBox(height: 10),
          InfoLine(icon: Icons.place_outlined, text: project.address),
          const SizedBox(height: 4),
          InfoLine(icon: Icons.business_center_outlined, text: project.client),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              _MiniTag(icon: Icons.description_outlined, label: '일지 $logCount건'),
              const SizedBox(width: 6),
              _MiniTag(icon: Icons.groups_outlined, label: '배정 $assignedCount명'),
              const SizedBox(width: 6),
              _MiniTag(
                icon: Icons.event_outlined,
                label: '시작 ${formatDate(state.startDateOf(project))}',
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  project.isActive ? '현장 운영 중' : '종료된 현장',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: () {
                  state.toggleProjectStatus(project.id);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        project.isActive
                            ? '‘${project.name}’을(를) 완료 처리했습니다.'
                            : '‘${project.name}’을(를) 진행중으로 되돌렸습니다.',
                      ),
                    ),
                  );
                },
                icon: Icon(
                  project.isActive
                      ? Icons.check_circle_outline_rounded
                      : Icons.restart_alt_rounded,
                  size: 17,
                ),
                label: Text(project.isActive ? '완료 처리' : '진행중으로'),
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  foregroundColor: project.isActive
                      ? const Color(0xFF1E9E6A)
                      : theme.colorScheme.primary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showProjectSheet(BuildContext context, AppState state) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (BuildContext sheetContext) => ProjectDetailSheet(
        state: state,
        projectId: project.id,
      ),
    );
  }
}

/// 프로젝트 상세 시트 — 기본 정보 · 지표 · 배정 인원 관리
///
/// showModalBottomSheet 화면은 AppScope 바깥(오버레이)에 뜨기 때문에
/// AppScope.of 대신 AppState 를 직접 받아 쓰고, 값이 바뀔 때마다
/// setState 로 다시 그립니다.
class ProjectDetailSheet extends StatefulWidget {
  const ProjectDetailSheet({
    super.key,
    required this.state,
    required this.projectId,
  });

  final AppState state;
  final String projectId;

  @override
  State<ProjectDetailSheet> createState() => _ProjectDetailSheetState();
}

class _ProjectDetailSheetState extends State<ProjectDetailSheet> {
  /// [+ 인원 배정] 을 눌러 직원 목록을 펼친 상태인지
  bool _picking = false;

  /// 시작일 변경 — 한국어 연·월·일 선택 대화상자로 고릅니다.
  Future<void> _editStartDate(
    BuildContext context,
    AppState state,
    Project project,
  ) async {
    final DateTime? picked = await showStartDatePicker(
      context,
      initialDate: state.startDateOf(project),
    );
    if (picked == null) return;
    state.updateProjectStartDate(project.id, picked);
    if (!context.mounted) return;
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '‘${project.name}’ 시작일을 ${formatDate(picked)}로 바꿨습니다.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final AppState state = widget.state;
    final Project? project = state.projectById(widget.projectId);

    if (project == null) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
          child: Text(
            '프로젝트 정보를 찾을 수 없습니다.',
            style: theme.textTheme.bodyMedium,
          ),
        ),
      );
    }

    final int logCount = state.logCountForProject(project.id);
    final int totalWorkerCount = state.totalWorkersForProject(project.id);
    final List<String> assigned = project.assignedEmployeeNames;
    final double maxHeight = MediaQuery.sizeOf(context).height * 0.86;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    project.name,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                    ),
                  ),
                ),
                ProjectStatusPill(status: project.status),
              ],
            ),
            const SizedBox(height: 12),
            InfoLine(icon: Icons.place_outlined, text: project.address),
            const SizedBox(height: 6),
            InfoLine(icon: Icons.business_center_outlined, text: project.client),
            const SizedBox(height: 16),
            Row(
              children: <Widget>[
                Expanded(
                  child: _DetailMetric(
                    label: '등록 일지',
                    value: '$logCount건',
                    icon: Icons.description_outlined,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _DetailMetric(
                    label: '총 투입인원',
                    value: '$totalWorkerCount명',
                    icon: Icons.groups_outlined,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // ── 시작일 (총 인원 지표 바로 아래·같은 상단 영역) ──────────
            _ProjectStartBanner(
              startDate: state.startDateOf(project),
              onEdit: () => _editStartDate(context, state, project),
            ),
            const SizedBox(height: 20),

            // ── 일자별 투입 인원 ─────────────────────────────────────────
            _DailyWorkforceSection(
              days: state.dailyWorkforceForProject(project.id),
            ),
            const SizedBox(height: 20),

            // ── 배정 인원 ────────────────────────────────────────────────
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    '배정 인원',
                    style: theme.textTheme.labelLarge
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                if (assigned.isNotEmpty)
                  Text(
                    '${assigned.length}명',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                const SizedBox(width: 4),
                TextButton.icon(
                  onPressed: () => setState(() => _picking = !_picking),
                  icon: Icon(
                    _picking
                        ? Icons.close_rounded
                        : Icons.person_add_alt_1_rounded,
                    size: 18,
                  ),
                  label: Text(_picking ? '닫기' : '+ 인원 배정'),
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                ),
              ],
            ),
            Text(
              '배정한 인원은 현장 일지 작성 시 투입 인원 기본값으로 불러옵니다.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontSize: 11.5,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 10),
            if (assigned.isEmpty)
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  '아직 배정된 인원이 없습니다. [+ 인원 배정]으로 회사 직원을 골라 추가해 보세요.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    height: 1.4,
                  ),
                ),
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  for (final String name in assigned)
                    InputChip(
                      label: Text(name),
                      onDeleted: () => setState(
                        () => state.toggleProjectMember(project.id, name),
                      ),
                      deleteIcon: const Icon(Icons.close_rounded, size: 16),
                      backgroundColor: theme.colorScheme.primary.withAlpha(18),
                      side: BorderSide.none,
                      labelStyle: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                ],
              ),

            if (_picking) ...<Widget>[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  children: <Widget>[
                    for (int i = 0; i < state.employees.length; i++) ...<Widget>[
                      if (i > 0) const Divider(height: 1),
                      _EmployeePickRow(
                        employee: state.employees[i],
                        selected:
                            assigned.contains(state.employees[i].name),
                        working:
                            state.checkedInToday(state.employees[i].name),
                        onTap: () => setState(
                          () => state.toggleProjectMember(
                            project.id,
                            state.employees[i].name,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],

            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {
                  state.toggleProjectStatus(project.id);
                  Navigator.of(context).pop();
                },
                icon: Icon(
                  project.isActive
                      ? Icons.check_circle_outline_rounded
                      : Icons.restart_alt_rounded,
                  size: 18,
                ),
                label: Text(project.isActive ? '이 현장 완료 처리' : '진행중으로 되돌리기'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 프로젝트 상세 시트 — 일별 출근 인원 목록
///
/// 현장 일지를 날짜별로 묶어 최근 날짜부터 보여 줍니다.
/// 줄마다 그날 인원수를 큰 배지로 보여 주고, 이름이 등록된 사람은 아래 칩으로 보입니다.
/// 일지가 아직 없는 오늘은 프로젝트 배정 인원으로 한 줄을 채우고,
/// 새 일지가 저장되거나 배정 인원이 바뀌면 다시 그릴 때 바로 반영됩니다.
class _DailyWorkforceSection extends StatelessWidget {
  const _DailyWorkforceSection({required this.days});

  final List<DailyWorkforce> days;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                '일별 출근 인원',
                style: theme.textTheme.labelLarge
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            if (days.isNotEmpty)
              Text(
                '${days.length}일 · 최신순',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
          ],
        ),
        const SizedBox(height: 3),
        Text(
          '날짜별로 몇 명이 나왔는지 모은 목록입니다. 현장 일지에 적힌 투입 인원과 이름이 함께 반영됩니다.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
            fontSize: 11.5,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 10),
        if (days.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              '아직 등록된 일지가 없습니다. 현장 일지를 저장하면 날짜별 인원이 여기에 표시됩니다.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                height: 1.4,
              ),
            ),
          )
        else
          for (int i = 0; i < days.length; i++)
            Padding(
              padding: EdgeInsets.only(bottom: i == days.length - 1 ? 0 : 8),
              child: _DailyWorkforceRow(item: days[i]),
            ),
      ],
    );
  }
}

/// 일별 출근 인원 한 줄 — 날짜(요일) · 인원수 배지 · 이름 칩
class _DailyWorkforceRow extends StatelessWidget {
  const _DailyWorkforceRow({required this.item});

  final DailyWorkforce item;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool isToday = isSameDay(item.day, dayOf(DateTime.now()));

    final String summary = item.hasLog
        ? '일지 ${item.logCount}건'
            '${item.names.isEmpty ? '' : ' · 이름 ${item.names.length}명 기록'}'
        : '아직 일지 없음 · 배정 인원';

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 11, 12, 12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                item.hasLog
                    ? Icons.event_note_rounded
                    : Icons.event_available_rounded,
                size: 15,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Row(
                  children: <Widget>[
                    Flexible(
                      child: Text(
                        formatKoreanDate(item.day),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.2,
                        ),
                      ),
                    ),
                    if (isToday) ...<Widget>[
                      const SizedBox(width: 6),
                      const StatusPill(
                        label: '오늘',
                        color: kReflectedColor,
                        icon: Icons.today_rounded,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _WorkerCountBadge(count: item.workerCount),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            summary,
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontSize: 11,
            ),
          ),
          if (item.names.isNotEmpty) ...<Widget>[
            const SizedBox(height: 9),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: <Widget>[
                for (final String name in item.names)
                  _WorkerNameChip(name: name),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// 하루 인원수 배지 — 줄 오른쪽에 `8명`처럼 큰 숫자로 보입니다.
class _WorkerCountBadge extends StatelessWidget {
  const _WorkerCountBadge({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: scheme.primary,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        '$count명',
        style: theme.textTheme.labelLarge?.copyWith(
          color: scheme.onPrimary,
          fontWeight: FontWeight.w800,
          fontSize: 13,
        ),
      ),
    );
  }
}

/// 일자별 인원 목록의 이름 칩
class _WorkerNameChip extends StatelessWidget {
  const _WorkerNameChip({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(
            Icons.person_rounded,
            size: 11,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(width: 3),
          Text(
            name,
            style: theme.textTheme.labelSmall?.copyWith(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: theme.colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}

/// 프로젝트 배정 인원 고르기 한 줄 (체크박스 + 이름/직무 + 출근중 배지)
class _EmployeePickRow extends StatelessWidget {
  const _EmployeePickRow({
    required this.employee,
    required this.selected,
    required this.working,
    required this.onTap,
  });

  final Employee employee;
  final bool selected;
  final bool working;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: <Widget>[
            Checkbox(
              value: selected,
              onChanged: (_) => onTap(),
              visualDensity: VisualDensity.compact,
            ),
            const SizedBox(width: 2),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    employee.name,
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  Text(
                    employee.role,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            if (working)
              const StatusPill(
                label: '출근',
                color: kAttendanceColor,
                icon: Icons.check_circle_rounded,
              ),
          ],
        ),
      ),
    );
  }
}

class _MiniTag extends StatelessWidget {
  const _MiniTag({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Flexible(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(icon, size: 12, color: theme.colorScheme.onSurfaceVariant),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontSize: 10,

                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// [12] 프로젝트 생성 다이얼로그
// -----------------------------------------------------------------------------

/// 다이얼로그가 돌려주는 입력값
class _ProjectDraft {
  const _ProjectDraft({
    required this.name,
    required this.address,
    required this.client,
    required this.startDate,
  });

  final String name;
  final String address;
  final String client;

  /// 현장 시작일 (기본값 오늘)
  final DateTime startDate;
}

class CreateProjectDialog extends StatefulWidget {
  const CreateProjectDialog({super.key});

  @override
  State<CreateProjectDialog> createState() => _CreateProjectDialogState();
}

class _CreateProjectDialogState extends State<CreateProjectDialog> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _clientController = TextEditingController();

  /// 현장 시작일 — 기본값은 오늘.
  DateTime _startDate = dayOf(DateTime.now());

  String? _errorText;

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    _clientController.dispose();
    super.dispose();
  }

  Future<void> _pickStartDate() async {
    final DateTime? picked = await showStartDatePicker(
      context,
      initialDate: _startDate,
    );
    if (picked == null) return;
    setState(() => _startDate = picked);
  }

  void _submit() {
    final String name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() => _errorText = '현장명은 필수입니다.');
      return;
    }
    Navigator.of(context).pop(
      _ProjectDraft(
        name: name,
        address: _addressController.text.trim(),
        client: _clientController.text.trim(),
        startDate: _startDate,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      title: const Text('새 프로젝트'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              '현장 정보를 입력하면 프로젝트 목록에 바로 추가됩니다.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _nameController,
              autofocus: true,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: '현장명 *',
                hintText: '예: 하남 A-3 물류센터',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _addressController,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: '주소',
                hintText: '예: 경기 하남시 망월동 1123',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _clientController,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _submit(),
              decoration: const InputDecoration(
                labelText: '발주처',
                hintText: '예: 대한건설(주)',
              ),
            ),
            const SizedBox(height: 10),
            InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: _pickStartDate,
              child: InputDecorator(
                decoration: const InputDecoration(
                  labelText: '시작일',
                  suffixIcon: Icon(Icons.edit_calendar_rounded, size: 20),
                ),
                child: Text(
                  '${formatDate(_startDate)}'
                  ' (${_kWeekdays[_startDate.weekday - 1]})',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            if (_errorText != null) ...<Widget>[
              const SizedBox(height: 10),
              Text(
                _errorText!,
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: theme.colorScheme.error),
              ),
            ],
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('취소'),
        ),
        FilledButton(
          onPressed: _submit,
          style: FilledButton.styleFrom(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: const Text('생성'),
        ),
      ],
    );
  }
}

// -----------------------------------------------------------------------------
// [13] 시작일 선택 — 한국어 연·월·일 대화상자
// -----------------------------------------------------------------------------

/// 시작일을 고르는 작은 대화상자.
///
/// 앱은 한국어로 쓰는데 showDatePicker 의 기본 화면은 영어라,
/// 연·월·일을 한국어로 고르는 대화상자를 따로 만들어 씁니다.
/// 취소하면 null 을 돌려줍니다.
Future<DateTime?> showStartDatePicker(
  BuildContext context, {
  required DateTime initialDate,
}) {
  return showDialog<DateTime>(
    context: context,
    builder: (BuildContext dialogContext) => _StartDatePickerDialog(
      initialDate: dayOf(initialDate),
    ),
  );
}

class _StartDatePickerDialog extends StatefulWidget {
  const _StartDatePickerDialog({required this.initialDate});

  final DateTime initialDate;

  @override
  State<_StartDatePickerDialog> createState() => _StartDatePickerDialogState();
}

class _StartDatePickerDialogState extends State<_StartDatePickerDialog> {
  late int _year;
  late int _month;
  late int _day;

  @override
  void initState() {
    super.initState();
    _year = widget.initialDate.year;
    _month = widget.initialDate.month;
    _day = widget.initialDate.day;
  }

  int _daysIn(int year, int month) => DateTime(year, month + 1, 0).day;

  DateTime get _value => DateTime(_year, _month, _day);

  void _changeYear(int year) {
    setState(() {
      _year = year;
      final int last = _daysIn(_year, _month);
      if (_day > last) _day = last;
    });
  }

  void _changeMonth(int month) {
    setState(() {
      _month = month;
      final int last = _daysIn(_year, _month);
      if (_day > last) _day = last;
    });
  }

  /// 연도 목록 — 처음 고른 해가 범위 밖이면 그 해까지 넓힙니다.
  List<int> get _years {
    final int thisYear = DateTime.now().year;
    final int first = widget.initialDate.year < thisYear - 10
        ? widget.initialDate.year
        : thisYear - 10;
    final int last = widget.initialDate.year > thisYear + 3
        ? widget.initialDate.year
        : thisYear + 3;
    return <int>[for (int y = first; y <= last; y++) y];
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      title: const Text('시작일 선택'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: scheme.primary.withAlpha(14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              formatKoreanDate(_value),
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
                color: scheme.primary,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: <Widget>[
              Expanded(
                flex: 4,
                child: _StartDateDropdown<int>(
                  label: '연도',
                  value: _year,
                  items: _years,
                  itemLabel: (int y) => '$y년',
                  onChanged: _changeYear,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 3,
                child: _StartDateDropdown<int>(
                  label: '월',
                  value: _month,
                  items: <int>[for (int m = 1; m <= 12; m++) m],
                  itemLabel: (int m) => '$m월',
                  onChanged: _changeMonth,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 3,
                child: _StartDateDropdown<int>(
                  label: '일',
                  value: _day,
                  items: <int>[
                    for (int d = 1; d <= _daysIn(_year, _month); d++) d,
                  ],
                  itemLabel: (int d) => '$d일',
                  onChanged: (int d) => setState(() => _day = d),
                ),
              ),
            ],
          ),
        ],
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('취소'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_value),
          style: FilledButton.styleFrom(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: const Text('저장'),
        ),
      ],
    );
  }
}

/// 시작일 대화상자의 연·월·일 드롭다운 한 칸
class _StartDateDropdown<T> extends StatelessWidget {
  const _StartDateDropdown({
    required this.label,
    required this.value,
    required this.items,
    required this.itemLabel,
    required this.onChanged,
  });

  final String label;
  final T value;
  final List<T> items;
  final String Function(T) itemLabel;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return InputDecorator(
      decoration: InputDecoration(
        labelText: label,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          isExpanded: true,
          isDense: true,
          style: theme.textTheme.bodyMedium,
          items: <DropdownMenuItem<T>>[
            for (final T item in items)
              DropdownMenuItem<T>(
                value: item,
                child: Text(
                  itemLabel(item),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
          onChanged: (T? picked) {
            if (picked != null) onChanged(picked);
          },
        ),
      ),
    );
  }
}
