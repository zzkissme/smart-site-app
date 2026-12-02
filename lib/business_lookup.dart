// =============================================================================
//  사업자등록번호 검증 — 10자리 체크섬 + (선택) 국세청 상태조회
// =============================================================================
//
//  사업자(관리자) 가입 화면과 `Google 가입 마무리`(사업자) 화면에서
//  사업자등록번호 10자리를 받고, 가입 전에 아래 순서로 확인합니다.
//
//   1) 모양 · 자릿수 — 숫자 10자리인지 (입력칸은 `000-00-00000` 으로 자동 포맷)
//   2) 체크섬 — 국세청 공식 가중치 [1, 3, 7, 1, 3, 7, 1, 3, 5] 규칙.
//      한 자리만 틀려도 통과하지 않으므로 오타 · 아무 숫자나 넣은 번호를 걸러냅니다.
//   3) 국세청 상태조회(선택) — 공공데이터포털 API 키([kBusinessStatusServiceKey])가
//      들어 있으면 계속사업자 / 휴업 / 폐업 / 미등록까지 실시간으로 확인합니다.
//
//  ▶ 3) 을 켜는 방법 (지금은 키가 비어 있어 2) 까지만 동작합니다)
//     1. https://www.data.go.kr 에서
//        '국세청_사업자등록정보 진위확인 및 상태조회 서비스' 활용신청 (무료)
//     2. 마이페이지 → 인증키(Encoding 아님 · Decoding) 복사
//     3. 아래 kBusinessStatusServiceKey 의 defaultValue 에 붙여 넣거나,
//        빌드할 때  --dart-define=NTS_SERVICE_KEY=발급받은키  로 넘깁니다.
//     · 키가 비어 있으면 상태조회를 건너뛰고 체크섬 통과로 가입을 마칩니다.
//     · 키가 있어도 네트워크 오류 · 할당량 초과로 조회하지 못하면 가입을 막지 않습니다.
//       (국세청 장애로 신규 가입이 전부 막히는 일을 피하려는 의도)
//
//  이 파일은 Flutter 화면 · Firebase 없이도 쓸 수 있는 순수 Dart 코드입니다.
// =============================================================================

import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

/// 사업자등록번호 체크섬 가중치 (국세청 규칙)
const List<int> kBusinessNumberWeights = <int>[1, 3, 7, 1, 3, 7, 1, 3, 5];

/// 국세청 사업자등록 상태조회 주소 (공공데이터포털)
const String kBusinessStatusEndpoint =
    'https://api.odcloud.kr/api/nts-businessman/v1/status';

/// 공공데이터포털 서비스 키 — 비어 있으면 체크섬 검증만 합니다.
///
/// 빌드:  flutter build web --release --dart-define=NTS_SERVICE_KEY=발급받은키
/// 또는 아래 defaultValue 에 키를 직접 넣어도 됩니다. (공개 저장소에 올릴 때 주의)
const String kBusinessStatusServiceKey = String.fromEnvironment(
  'NTS_SERVICE_KEY',
  defaultValue: '',
);

/// 하이픈 · 공백을 뺀 숫자만 남깁니다. (예: `124-81-00998` → `1248100998`)
String businessNumberDigits(String raw) => raw.replaceAll(RegExp(r'[^0-9]'), '');

/// `1248100998` → `124-81-00998` (10자리가 아니면 들어온 값을 그대로)
String formatBusinessNumber(String raw) {
  final String digits = businessNumberDigits(raw);
  if (digits.length != 10) return raw;
  return '${digits.substring(0, 3)}-${digits.substring(3, 5)}-${digits.substring(5)}';
}

/// 10자리 사업자등록번호의 체크섬(마지막 자리)이 맞는지.
///
/// 합계 = Σ(앞 9자리 × 가중치) + (9번째 자리 × 5 의 십의 자리)
/// 검증 숫자 = (10 - 합계 % 10) % 10  → 마지막 자리와 같아야 합니다.
bool isValidBusinessNumber(String raw) {
  final String digits = businessNumberDigits(raw);
  if (digits.length != 10) return false;
  final List<int> numbers =
      digits.split('').map((String e) => int.parse(e)).toList(growable: false);
  int sum = 0;
  for (int i = 0; i < kBusinessNumberWeights.length; i++) {
    sum += numbers[i] * kBusinessNumberWeights[i];
  }
  sum += (numbers[8] * 5) ~/ 10;
  final int check = (10 - sum % 10) % 10;
  return check == numbers[9];
}

/// 입력칸 검증 — 통과하면 null, 아니면 화면에 그대로 보여 줄 안내 문구.
String? validateBusinessNumber(String raw) {
  final String digits = businessNumberDigits(raw);
  if (digits.isEmpty) return '사업자등록번호를 입력해 주세요.';
  if (digits.length != 10) {
    return '사업자등록번호는 10자리 숫자입니다. (예: 124-81-00998)';
  }
  if (!isValidBusinessNumber(digits)) {
    return '사업자등록번호가 올바르지 않습니다. 숫자를 다시 확인해 주세요.';
  }
  return null;
}

/// 국세청 상태조회 결과 한 건
class BusinessStatus {
  const BusinessStatus({
    required this.businessNumber,
    required this.stateCode,
    required this.stateText,
    this.taxType = '',
    this.endDate = '',
  });

  /// 조회한 번호 (숫자 10자리)
  final String businessNumber;

  /// `01` 계속사업자 · `02` 휴업 · `03` 폐업 · 그 외(빈 값 포함) 미등록/알 수 없음
  final String stateCode;

  /// 화면에 보여 줄 상태 이름 (계속사업자 · 휴업 · 폐업 …)
  final String stateText;

  /// 과세 유형 (예: 부가가치세 일반과세자)
  final String taxType;

  /// 폐업일 (없으면 빈 문자열)
  final String endDate;

  bool get isActive => stateCode == '01';
  bool get isSuspended => stateCode == '02';
  bool get isClosed => stateCode == '03';

  /// 국세청에 등록되지 않은 번호인지
  bool get isNotFound => stateCode.isEmpty;

  /// `계속사업자` · `폐업(2026-01-31)` 처럼 한 줄로 보여 줄 이름
  String get label {
    if (isNotFound) return '국세청에 등록되지 않은 번호';
    if (isClosed && endDate.isNotEmpty) return '$stateText ($endDate)';
    return stateText;
  }
}

/// 국세청 사업자등록 상태조회 클라이언트 (공공데이터포털)
///
/// - 서비스 키가 없으면 [canLookupStatus] 가 false 이고 [lookupStatus] 는 null 을 돌려줍니다.
/// - 조회 실패(네트워크 · 할당량 초과 · 형식 오류)도 null — 가입을 막지 않습니다.
class BusinessRegistryClient {
  BusinessRegistryClient({
    http.Client? httpClient,
    String? serviceKey,
    this.timeout = const Duration(seconds: 8),
  })  : _http = httpClient ?? http.Client(),
        serviceKey = (serviceKey ?? kBusinessStatusServiceKey).trim();

  final http.Client _http;
  final String serviceKey;
  final Duration timeout;

  /// 실제 상태조회를 할 수 있는지 (서비스 키가 들어 있는지)
  bool get canLookupStatus => serviceKey.isNotEmpty;

  /// 사업자등록번호 한 건의 상태를 조회합니다. 못 하면 null.
  Future<BusinessStatus?> lookupStatus(String raw) async {
    if (!canLookupStatus) return null;
    final String digits = businessNumberDigits(raw);
    if (digits.length != 10) return null;

    final Uri uri = Uri.parse(
      '$kBusinessStatusEndpoint?serviceKey=${Uri.encodeQueryComponent(serviceKey)}',
    );
    try {
      final http.Response response = await _http
          .post(
            uri,
            headers: const <String, String>{
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode(<String, Object?>{
              'b_no': <String>[digits],
            }),
          )
          .timeout(timeout);
      if (response.statusCode != 200) return null;

      final Object? decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is! Map<String, dynamic>) return null;
      final Object? rows = decoded['data'];
      if (rows is! List || rows.isEmpty) return null;
      final Object? first = rows.first;
      if (first is! Map) return null;

      return BusinessStatus(
        businessNumber: (first['b_no'] as String?) ?? digits,
        stateCode: ((first['b_stt_cd'] as String?) ?? '').trim(),
        stateText: ((first['b_stt'] as String?) ?? '').trim(),
        taxType: ((first['tax_type'] as String?) ?? '').trim(),
        endDate: ((first['end_dt'] as String?) ?? '').trim(),
      );
    } catch (_) {
      // 네트워크 · 시간초과 · 응답 형식 오류 — 조회하지 못한 것으로 봅니다.
      return null;
    }
  }
}

/// 사업자등록번호를 확인합니다. 통과하면 null, 아니면 화면에 보여 줄 안내 문구.
///
/// [registry] 가 없으면 서비스 키 설정([kBusinessStatusServiceKey])을 읽어
/// 상태조회를 시도합니다. (키가 없으면 체크섬까지만)
Future<String?> verifyBusinessNumber(
  String raw, {
  BusinessRegistryClient? registry,
}) async {
  final String? formatError = validateBusinessNumber(raw);
  if (formatError != null) return formatError;

  final BusinessRegistryClient client = registry ?? BusinessRegistryClient();
  if (!client.canLookupStatus) return null;

  final BusinessStatus? status = await client.lookupStatus(raw);
  if (status == null) return null; // 조회 실패는 가입을 막지 않음
  if (status.isNotFound) {
    return '국세청에 등록되지 않은 사업자등록번호입니다. 번호를 다시 확인해 주세요.';
  }
  if (status.isClosed) {
    return '폐업한 사업자등록번호입니다${status.endDate.isEmpty ? '' : ' (${status.endDate})'}. 다른 번호로 가입해 주세요.';
  }
  return null; // 계속사업자 · 휴업은 통과
}
