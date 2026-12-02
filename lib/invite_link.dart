// =============================================================================
//  초대 링크 — 업체 코드를 주소에 담아 직원에게 보내는 링크
// =============================================================================
//
//  사업자가 대시보드 `우리 업체` 카드나 프로필 시트에서 복사 버튼을 누르면
//  코드 문자열(SITE-1234) 대신 아래 같은 주소를 복사합니다.
//
//      https://zzkissme.github.io/smart-site-app/?code=SITE-1234
//
//  직원이 그 링크를 열면 앱이 주소의 `code` 를 읽어
//  **회원가입 → 직원 가입** 탭으로 열리고 업체 코드 칸이 미리 채워집니다.
//  (Google로 계속하기로 처음 가입해도 `Google 가입 마무리` 화면에서
//   직원 선택 + 업체 코드가 그대로 이어집니다)
//
//  · 이 파일은 화면 · Firebase 와 상관없는 순수 함수만 둡니다. (테스트하기 쉽게)
//  · 주소는 지금 앱이 열려 있는 주소(Uri.base)를 그대로 씁니다. 그래서
//    로컬(localhost) · 미리보기 배포본 · 실제 배포본 어디서 눌러도 그 주소로 만들어집니다.
//  · http/https 가 아닌 곳(위젯 테스트의 file:// 등)에서는 배포 주소를 씁니다.
// =============================================================================

/// 배포된 앱 주소 — 주소를 읽을 수 없는 환경(테스트 · 데스크톱)에서 쓰는 기본값
const String kInviteLinkFallbackBase = 'https://zzkissme.github.io/smart-site-app/';

/// 초대 링크의 쿼리 파라미터 이름
const String kInviteCodeParam = 'code';

/// 업체 코드로 초대 링크를 만듭니다.
///
/// [baseUri] 를 넘기지 않으면 지금 앱이 열려 있는 주소([Uri.base])를 씁니다.
/// 기존 쿼리(`?v=406900e` 같은 캐시 버전)와 해시는 지우고 `?code=...` 만 남깁니다.
String buildInviteLink(String code, {Uri? baseUri}) {
  final String trimmed = code.trim();
  final Uri base = baseUri ?? Uri.base;
  if (trimmed.isEmpty) return kInviteLinkFallbackBase;

  final bool usable = (base.scheme == 'http' || base.scheme == 'https') &&
      base.host.isNotEmpty;
  if (!usable) {
    return '$kInviteLinkFallbackBase'
        '?$kInviteCodeParam=${Uri.encodeQueryComponent(trimmed)}';
  }

  final String path = base.path.isEmpty ? '/' : base.path;
  return base
      .removeFragment()
      .replace(
        path: path,
        queryParameters: <String, String>{kInviteCodeParam: trimmed},
      )
      .toString();
}

/// 주소에 담긴 업체 코드를 읽습니다. 없거나 쓸 수 없는 값이면 null.
///
/// · `?code=SITE-1234` — 일반적인 경우
/// · `#/signup?code=SITE-1234`, `#code=SITE-1234` — 해시 라우팅을 쓰는 경우(방어적)
String? inviteCodeFromUri(Uri uri) {
  final String? direct = normalizeInviteCode(uri.queryParameters[kInviteCodeParam]);
  if (direct != null) return direct;

  final String fragment = uri.fragment;
  if (fragment.isEmpty) return null;
  final int question = fragment.indexOf('?');
  final String fragmentQuery =
      question >= 0 ? fragment.substring(question + 1) : fragment;
  if (!fragmentQuery.contains('$kInviteCodeParam=')) return null;
  try {
    final Map<String, String> params = Uri.splitQueryString(fragmentQuery);
    return normalizeInviteCode(params[kInviteCodeParam]);
  } catch (_) {
    return null;
  }
}

/// 주소에서 읽은 값을 업체 코드로 쓸 수 있는지 확인하고 다듬습니다.
///
/// 빈 값 · 공백 · 너무 길거나 특수문자가 섞인 값은 무시합니다.
/// (주소는 누구나 만들 수 있으므로 화면에 그대로 넣기 전에 한 번 거릅니다)
String? normalizeInviteCode(String? raw) {
  if (raw == null) return null;
  final String value = raw.trim();
  if (!looksLikeCompanyCode(value)) return null;
  return value.toUpperCase();
}

/// 업체 코드로 볼 수 있는 모양인지 — 영문 · 숫자 · 하이픈 3~24자
bool looksLikeCompanyCode(String value) {
  return RegExp(r'^[A-Za-z0-9-]{3,24}$').hasMatch(value.trim());
}
