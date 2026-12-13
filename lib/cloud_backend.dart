// =============================================================================
//  PocketBase 연동 백엔드 — Auth(로그인) + 실시간 레코드 구독
// =============================================================================
//
//  이 파일만 서버(PocketBase)를 직접 씁니다. 화면 코드(lib/main.dart)는
//  CloudBackend 를 통해서만 서버를 만지므로,
//    - 웹 실행: main() 에서 CloudBackend.initialize() 후 AppState 에 넘김
//    - 위젯 테스트: CloudBackend 없이 AppState 를 만들어 인메모리로 동작
//  두 경우를 같은 화면 코드로 다룰 수 있습니다.
//
//  PocketBase 구조 (https://sachun.i234.me)
//    company_codes/{code}      업체 코드 → 업체 색인 (공개 읽기 · 이름만)
//    companies/{companyId}     업체 (name, code, ownerName, ownerUid, businessNumber, createdAt)
//    users/{id}                계정 (auth 컬렉션 · email, name, role, companyId, jobTitle, hasAdminAccess)
//    projects/{id}             현장          (companyId 로 업체 구분)
//    attendance/{id}           출근 기록     (companyId)
//    daily_logs/{id}           현장 일지     (companyId · 사진은 photoFiles 다중 파일)
//
//  사진은 base64 문서 대신 PocketBase 파일 필드(daily_logs.photoFiles, 20장 · 장당
//  20MB)에 실제 JPEG 파일로 저장합니다. 일지 문서에는 사진 설명(photos JSON)만 둡니다.
//
//  실시간: PocketBase 는 SSE(/api/realtime)로 create·update·delete 를 알려 줍니다.
//  구독이 오면 해당 컬렉션을 다시 읽어 화면에 넘깁니다(자료가 적어 이 방식이 단순·안전).
// =============================================================================

import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'pb_platform.dart' as platform;

/// PocketBase 서버 주소 (집 NAS)
const String kPocketBaseUrl = 'https://sachun.i234.me';

/// 라이브 데모 주소 — 로그인 리디렉션 기본값
const String kWebAppUrl = 'https://zzkissme.github.io/smart-site-app/';

const String _authKey = 'ods_auth_v1';
const String _oauthKey = 'ods_oauth_v1';

// -----------------------------------------------------------------------------
// 결과 타입
// -----------------------------------------------------------------------------

/// 서버 쪽에서 생긴 오류 — [message] 는 화면에 그대로 보여 줄 한국어 문구입니다.
class CloudException implements Exception {
  const CloudException(this.code, this.message);

  final String code;
  final String message;

  @override
  String toString() => 'CloudException($code): $message';
}

/// PocketBase `companies/{id}` 한 건
class CloudCompany {
  const CloudCompany({
    required this.id,
    required this.name,
    required this.code,
    required this.ownerName,
    required this.createdAt,
    this.businessNumber = '',
  });

  final String id;
  final String name;
  final String code;
  final String ownerName;
  final DateTime createdAt;

  /// 사업자등록번호 (숫자 10자리 · 사업자 가입 때 저장 · 예전 문서는 빈 문자열)
  final String businessNumber;
}

/// PocketBase `users/{id}` 한 건
class CloudAccount {
  const CloudAccount({
    required this.uid,
    required this.email,
    required this.name,
    required this.role,
    required this.companyId,
    this.jobTitle = '',
    this.hasAdminAccess = false,
  });

  final String uid;
  final String email;

  /// 'owner' | 'employee'
  final String role;
  final String name;
  final String companyId;
  final String jobTitle;

  /// 사업자가 직원에게 준 관리자 권한 (users.hasAdminAccess)
  /// — 사업자는 이 값과 관계없이 항상 관리자 화면을 씁니다.
  final bool hasAdminAccess;

  bool get isOwner => role == 'owner';

  /// 관리자 화면(대시보드 · 직원 출근 · 프로젝트)을 쓸 수 있는 계정인지
  bool get canUseAdminWorkspace => isOwner || hasAdminAccess;
}

/// 로그인 · 가입 결과 — 계정과 그 계정이 속한 업체
class CloudSession {
  const CloudSession({required this.account, required this.company});

  final CloudAccount account;
  final CloudCompany company;
}

/// Google 로그인으로 확인된 계정 — users 레코드를 읽기 전 단계입니다.
class GoogleAuthUser {
  const GoogleAuthUser({
    required this.uid,
    required this.email,
    required this.displayName,
    this.photoUrl,
  });

  final String uid;
  final String email;

  /// Google 프로필 이름 — 가입 마무리 화면의 이름 칸 기본값입니다. (없으면 빈 문자열)
  final String displayName;
  final String? photoUrl;

  /// 이름 칸 기본값 — Google 이름이 없으면 이메일 앞부분을 씁니다.
  String get suggestedName {
    final String name = displayName.trim();
    if (name.isNotEmpty) return name;
    final int at = email.indexOf('@');
    return at > 0 ? email.substring(0, at) : '';
  }
}

/// Google 로그인 창을 여는 클라이언트.
abstract class GoogleAuthClient {
  /// Google 로그인 창을 엽니다.
  /// · 인증이 끝나면 Google 계정 정보
  /// · 화면을 떠나 Google 로그인으로 넘어갔으면 null
  /// · 실패하면 [CloudException]
  Future<GoogleAuthUser?> signInWithGoogle();

  /// Google 로그인에서 돌아온 결과 (없으면 null)
  Future<GoogleAuthUser?> takeGoogleRedirectResult();
}

/// 일지에 저장할 사진 한 장 — 화면에서 고르고 압축까지 끝난 JPEG 바이트.
class CloudPhotoUpload {
  const CloudPhotoUpload({
    required this.id,
    required this.label,
    required this.order,
    required this.bytes,
    this.createdAt,
  });

  final String id;
  final String label;
  final int order;
  final Uint8List bytes;
  final DateTime? createdAt;
}

/// 일지 사진 한 장 (서버 파일을 내려받아 바이트로 들고 있습니다)
class CloudLogPhoto {
  const CloudLogPhoto({
    required this.id,
    required this.label,
    required this.order,
    required this.bytes,
    this.createdAt,
  });

  final String id;

  /// 사진 설명 (일지 화면의 캡션 = label)
  final String label;
  final int order;
  final Uint8List bytes;
  final DateTime? createdAt;
}

// -----------------------------------------------------------------------------
// 백엔드
// -----------------------------------------------------------------------------

class CloudBackend implements GoogleAuthClient {
  CloudBackend({http.Client? client, String baseUrl = kPocketBaseUrl})
      : _client = client ?? http.Client(),
        _baseUrl = baseUrl.endsWith('/')
            ? baseUrl.substring(0, baseUrl.length - 1)
            : baseUrl {
    _restoreStoredAuth();
  }

  final http.Client _client;
  final String _baseUrl;

  String? _token;
  Map<String, dynamic>? _record;

  final StreamController<String?> _authChanges =
      StreamController<String?>.broadcast();

  /// PocketBase 앱 초기화 후 백엔드를 만듭니다. (main 에서 한 번)
  static Future<CloudBackend> initialize() async => CloudBackend();

  // ── 세션 ───────────────────────────────────────────────────────────────────

  /// 지금 로그인되어 있는 계정 id (없으면 null)
  String? get currentUid => _record?['id'] as String?;

  String? get currentEmail => _record?['email'] as String?;

  /// 로그인 상태 변화 (로그인 · 로그아웃)
  Stream<String?> authUidChanges() async* {
    yield currentUid;
    yield* _authChanges.stream;
  }

  Future<void> signOut() async {
    _token = null;
    _record = null;
    platform.removeStored(_authKey);
    _authChanges.add(null);
  }

  /// 이메일 · 비밀번호 로그인
  Future<CloudSession> signIn({
    required String email,
    required String password,
  }) async {
    final Map<String, dynamic> data;
    try {
      data = await _api(
        'POST',
        '/api/collections/users/auth-with-password',
        body: <String, dynamic>{
          'identity': email.trim(),
          'password': password,
        },
        auth: false,
      );
    } on CloudException catch (error) {
      if (error.code == 'invalid-request' || error.code == 'forbidden') {
        throw const CloudException(
          'invalid-credential',
          '이메일 또는 비밀번호가 올바르지 않습니다.',
        );
      }
      throw CloudException(error.code, friendlyAuthError(error.code));
    }
    _applyAuth(data);
    return _loadSignedInSession();
  }

  /// 앱을 새로 열었을 때(새로고침 포함) 이미 로그인된 사용자의 자료를 다시 읽습니다.
  Future<CloudSession?> restoreSession() async {
    if (_token == null) return null;
    try {
      final Map<String, dynamic> data = await _api(
        'POST',
        '/api/collections/users/auth-refresh',
      );
      _applyAuth(data);
    } on CloudException catch (error) {
      if (error.code == 'unauthorized' || error.code == 'forbidden') {
        await signOut();
        return null;
      }
      // 네트워크 문제라면 들고 있던 계정 정보로 계속 시도합니다.
    }
    return _loadSignedInSession();
  }

  Future<CloudSession> _loadSignedInSession() async {
    final Map<String, dynamic>? record = _record;
    if (record == null || _token == null) {
      throw const CloudException('not-signed-in', '로그인이 필요합니다.');
    }
    final CloudAccount account = _accountFromRecord(record);
    if (account.companyId.isEmpty) {
      throw const CloudException(
        'account-doc-missing',
        '계정 정보를 찾을 수 없습니다. 다시 가입해 주세요.',
      );
    }
    final CloudCompany? company = await _loadCompany(account.companyId);
    if (company == null) {
      await signOut();
      throw const CloudException(
        'company-doc-missing',
        '업체 정보를 찾을 수 없습니다. 사업자에게 업체 코드를 확인해 주세요.',
      );
    }
    _authChanges.add(account.uid);
    return CloudSession(account: account, company: company);
  }

  void _applyAuth(Map<String, dynamic> data) {
    final Object? token = data['token'];
    final Object? record = data['record'];
    if (token is String && record is Map) {
      _token = token;
      _record = Map<String, dynamic>.from(record);
      platform.writeStored(
        _authKey,
        jsonEncode(<String, dynamic>{'token': _token, 'record': _record}),
      );
      _authChanges.add(currentUid);
    }
  }

  void _restoreStoredAuth() {
    final String? raw = platform.readStored(_authKey);
    if (raw == null || raw.isEmpty) return;
    try {
      final Map<String, dynamic> stored =
          jsonDecode(raw) as Map<String, dynamic>;
      final Object? token = stored['token'];
      final Object? record = stored['record'];
      if (token is String && record is Map) {
        _token = token;
        _record = Map<String, dynamic>.from(record);
      }
    } catch (_) {
      platform.removeStored(_authKey);
    }
  }

  Future<CloudCompany?> _loadCompany(String companyId) async {
    if (companyId.isEmpty) return null;
    final Map<String, dynamic>? data = await _tryGet(
      '/api/collections/companies/records/${Uri.encodeComponent(companyId)}',
    );
    if (data == null) return null;
    return _companyFromRecord(data);
  }

  // ── Google 로그인 ───────────────────────────────────────────────────────────

  /// Google 계정으로 로그인합니다.
  ///
  /// PocketBase 는 Google 승인 화면 주소(authURL)를 만들어 주고, 로그인이 끝나면
  /// 우리 앱 주소(`?code=...&state=...`)로 돌아옵니다. 그래서 이 함수는 화면을
  /// 떠나기만 하고(null), 돌아온 결과는 [takeGoogleRedirectResult] 가 받습니다.
  @override
  Future<GoogleAuthUser?> signInWithGoogle() async {
    final Map<String, dynamic> methods = await _api(
      'GET',
      '/api/collections/users/auth-methods',
      auth: false,
    );
    final Object? oauth2 = methods['oauth2'];
    Map<String, dynamic>? google;
    if (oauth2 is Map) {
      final Object? providers = oauth2['providers'];
      if (providers is List) {
        for (final Object? item in providers) {
          if (item is Map && item['name'] == 'google') {
            google = Map<String, dynamic>.from(item);
            break;
          }
        }
      }
    }
    if (google == null) {
      throw const CloudException(
        'google-not-configured',
        'Google 로그인이 아직 설정되지 않았습니다. 이메일로 로그인해 주세요.',
      );
    }
    final String redirectUrl = _appRedirectUrl();
    platform.writeStored(
      _oauthKey,
      jsonEncode(<String, dynamic>{
        'state': google['state'],
        'verifier': google['codeVerifier'],
        'redirect': redirectUrl,
      }),
    );
    final String authUrl = (google['authURL'] ?? google['authUrl'] ?? '') as String;
    if (authUrl.isEmpty) {
      throw const CloudException(
        'google-sign-in-failed',
        'Google 로그인을 시작하지 못했습니다. 잠시 후 다시 시도해 주세요.',
      );
    }
    platform.assignHref('$authUrl$redirectUrl');
    return null;
  }

  /// Google 로그인에서 돌아왔을 때의 결과 — 주소의 code · state 를 교환합니다.
  @override
  Future<GoogleAuthUser?> takeGoogleRedirectResult() async {
    final String href = platform.currentHref();
    if (href.isEmpty) return null;
    final Uri? uri = Uri.tryParse(href);
    if (uri == null) return null;
    final String? code = uri.queryParameters['code'];
    final String? state = uri.queryParameters['state'];
    if (code == null || code.isEmpty || state == null || state.isEmpty) {
      return null; // 초대 링크(?code=SITE-0000) 등 다른 목적의 주소
    }
    final String? storedRaw = platform.readStored(_oauthKey);
    if (storedRaw == null || storedRaw.isEmpty) return null;
    Map<String, dynamic> stored;
    try {
      stored = jsonDecode(storedRaw) as Map<String, dynamic>;
    } catch (_) {
      platform.removeStored(_oauthKey);
      return null;
    }
    if (stored['state'] != state) {
      platform.removeStored(_oauthKey);
      throw const CloudException(
        'oauth-state-mismatch',
        'Google 로그인 확인 값이 맞지 않습니다. 다시 시도해 주세요.',
      );
    }
    final String redirectUrl =
        (stored['redirect'] as String?)?.isNotEmpty == true
            ? stored['redirect'] as String
            : _appRedirectUrl();
    final Map<String, dynamic> data = await _api(
      'POST',
      '/api/collections/users/auth-with-oauth2',
      body: <String, dynamic>{
        'provider': 'google',
        'code': code,
        'codeVerifier': stored['verifier'],
        'redirectURL': redirectUrl,
      },
      auth: false,
    );
    platform.removeStored(_oauthKey);
    platform.replaceHref(redirectUrl); // 주소에서 code/state 지우기
    _applyAuth(data);
    final Map<String, dynamic>? record = _record;
    if (record == null) return null;
    return _googleUserFromRecord(record);
  }

  /// Google 인증이 끝난 뒤, users 레코드로 세션을 만듭니다.
  ///
  /// 아직 가입을 마치지 않은 계정(companyId 없음)이면 null 을 돌려주고
  /// **로그아웃하지 않습니다** — 화면은 `Google 가입 마무리` 로 넘어갑니다.
  Future<CloudSession?> loadGoogleSession() async {
    final Map<String, dynamic>? record = _record;
    if (record == null) {
      throw const CloudException(
        'not-signed-in',
        'Google 로그인이 끝나지 않았습니다. 다시 시도해 주세요.',
      );
    }
    final CloudAccount account = _accountFromRecord(record);
    if (account.companyId.isEmpty || account.role.isEmpty) return null;
    final CloudCompany? company = await _loadCompany(account.companyId);
    if (company == null) {
      await signOut();
      throw const CloudException(
        'company-doc-missing',
        '업체 정보를 찾을 수 없습니다. 사업자에게 업체 코드를 확인해 주세요.',
      );
    }
    return CloudSession(account: account, company: company);
  }

  /// Google 가입 마무리 — 사업자(관리자).
  Future<CloudSession> completeGoogleSignUpOwner({
    required String companyName,
    required String name,
    String businessNumber = '',
  }) async {
    final Map<String, dynamic> record = _requireRecord();
    final String uid = record['id'] as String;
    final String company = companyName.trim();
    if (company.isEmpty) {
      throw const CloudException('missing-company', '회사명을 입력해 주세요.');
    }
    final String email = (record['email'] as String? ?? '').trim();
    if (email.isEmpty) {
      throw const CloudException(
        'missing-email',
        'Google 계정의 이메일을 읽지 못했습니다. 다른 계정으로 시도해 주세요.',
      );
    }
    final String googleName = (record['name'] as String? ?? '').trim();
    final String ownerName =
        name.trim().isNotEmpty ? name.trim() : (googleName.isNotEmpty ? googleName : '사업자');
    final String code = await _uniqueCompanyCode();
    final DateTime now = DateTime.now();
    final Map<String, dynamic> companyRecord = await _api(
      'POST',
      '/api/collections/companies/records',
      body: <String, dynamic>{
        'name': company,
        'code': code,
        'ownerName': ownerName,
        'ownerUid': uid,
        'businessNumber': businessNumber,
        'createdAt': _dateValue(now),
      },
    );
    final String companyId = companyRecord['id'] as String;
    await _api(
      'POST',
      '/api/collections/company_codes/records',
      body: <String, dynamic>{
        'id': code,
        'code': code,
        'companyId': companyId,
        'name': company,
      },
    );
    final Map<String, dynamic> updated = await _api(
      'PATCH',
      '/api/collections/users/records/$uid',
      body: <String, dynamic>{
        'companyId': companyId,
        'role': 'owner',
        'name': ownerName,
        'jobTitle': '',
        'hasAdminAccess': true,
      },
    );
    _record = Map<String, dynamic>.from(updated);
    _persistAuth();
    return CloudSession(
      account: _accountFromRecord(_record!),
      company: _companyFromRecord(companyRecord),
    );
  }

  /// Google 가입 마무리 — 직원.
  Future<CloudSession> completeGoogleSignUpEmployee({
    required String code,
    required String name,
    required String jobTitle,
  }) async {
    final Map<String, dynamic> record = _requireRecord();
    final String uid = record['id'] as String;
    final String employeeName = name.trim();
    if (employeeName.isEmpty) {
      throw const CloudException('missing-name', '이름을 입력해 주세요.');
    }
    final CloudCompany? company = await findCompanyByCode(code);
    if (company == null) {
      throw const CloudException(
        'company-not-found',
        '업체 코드를 찾을 수 없습니다. 사업자에게 코드를 확인해 주세요.',
      );
    }
    final Map<String, dynamic> updated = await _api(
      'PATCH',
      '/api/collections/users/records/$uid',
      body: <String, dynamic>{
        'companyId': company.id,
        'role': 'employee',
        'name': employeeName,
        'jobTitle': jobTitle.trim(),
        'hasAdminAccess': false,
      },
    );
    _record = Map<String, dynamic>.from(updated);
    _persistAuth();
    final CloudCompany? joined = await _loadCompany(company.id);
    return CloudSession(
      account: _accountFromRecord(_record!),
      company: joined ?? company,
    );
  }

  Map<String, dynamic> _requireRecord() {
    final Map<String, dynamic>? record = _record;
    if (record == null || _token == null) {
      throw const CloudException(
        'not-signed-in',
        'Google 로그인 정보가 만료되었습니다. 다시 로그인해 주세요.',
      );
    }
    return record;
  }

  void _persistAuth() {
    if (_token == null || _record == null) return;
    platform.writeStored(
      _authKey,
      jsonEncode(<String, dynamic>{'token': _token, 'record': _record}),
    );
  }

  // ── 회원가입 ───────────────────────────────────────────────────────────────

  /// 사업자 가입 — 계정 → 업체 + 고유 업체 코드 → 계정에 업체 연결
  Future<CloudSession> signUpOwner({
    required String companyName,
    required String ownerName,
    required String email,
    required String password,
    String businessNumber = '',
  }) async {
    final String mail = email.trim();
    final Map<String, dynamic> created = await _api(
      'POST',
      '/api/collections/users/records',
      body: <String, dynamic>{
        'email': mail,
        'password': password,
        'passwordConfirm': password,
        'emailVisibility': true,
        'name': ownerName,
        'role': 'owner',
        'companyId': '',
        'jobTitle': '',
        'hasAdminAccess': true,
      },
      auth: false,
    );
    final String uid = created['id'] as String;

    try {
      final Map<String, dynamic> auth = await _api(
        'POST',
        '/api/collections/users/auth-with-password',
        body: <String, dynamic>{'identity': mail, 'password': password},
        auth: false,
      );
      _applyAuth(auth);

      final String code = await _uniqueCompanyCode();
      final DateTime now = DateTime.now();
      final Map<String, dynamic> companyRecord = await _api(
        'POST',
        '/api/collections/companies/records',
        body: <String, dynamic>{
          'name': companyName,
          'code': code,
          'ownerName': ownerName,
          'ownerUid': uid,
          'businessNumber': businessNumber,
          'createdAt': _dateValue(now),
        },
      );
      final String companyId = companyRecord['id'] as String;
      await _api(
        'POST',
        '/api/collections/company_codes/records',
        body: <String, dynamic>{
          'id': code,
          'code': code,
          'companyId': companyId,
          'name': companyName,
        },
      );
      final Map<String, dynamic> updated = await _api(
        'PATCH',
        '/api/collections/users/records/$uid',
        body: <String, dynamic>{'companyId': companyId},
      );
      _record = Map<String, dynamic>.from(updated);
      _persistAuth();
      return CloudSession(
        account: _accountFromRecord(_record!),
        company: _companyFromRecord(companyRecord),
      );
    } catch (error) {
      // 업체 문서를 남기지 못했으면 방금 만든 계정도 지워 다시 가입할 수 있게 합니다.
      try {
        await _api('DELETE', '/api/collections/users/records/$uid');
      } catch (_) {
        // 권한이 없어 지우지 못하면 그대로 두고 원래 오류를 알립니다.
      }
      await signOut();
      if (error is CloudException) rethrow;
      throw CloudException('signup-failed', friendlyFirestoreError(error));
    }
  }

  /// 직원 가입 — 업체 코드로 업체를 찾고 계정을 만듭니다.
  Future<CloudSession> signUpEmployee({
    required String code,
    required String name,
    required String jobTitle,
    required String email,
    required String password,
  }) async {
    final CloudCompany? company = await findCompanyByCode(code);
    if (company == null) {
      throw const CloudException(
        'company-not-found',
        '업체 코드를 찾을 수 없습니다. 사업자에게 코드를 확인해 주세요.',
      );
    }
    final String mail = email.trim();
    await _api(
      'POST',
      '/api/collections/users/records',
      body: <String, dynamic>{
        'email': mail,
        'password': password,
        'passwordConfirm': password,
        'emailVisibility': true,
        'name': name,
        'role': 'employee',
        'companyId': company.id,
        'jobTitle': jobTitle,
        'hasAdminAccess': false,
      },
      auth: false,
    );
    final Map<String, dynamic> auth = await _api(
      'POST',
      '/api/collections/users/auth-with-password',
      body: <String, dynamic>{'identity': mail, 'password': password},
      auth: false,
    );
    _applyAuth(auth);
    final CloudCompany? joined = await _loadCompany(company.id);
    return CloudSession(
      account: _accountFromRecord(_requireRecord()),
      company: joined ?? company,
    );
  }

  /// 업체 코드로 업체 조회 — 직원 가입 화면의 실시간 확인과 가입 제출에 씁니다.
  Future<CloudCompany?> findCompanyByCode(String code) async {
    final List<String> candidates = companyCodeCandidates(code);
    if (candidates.isEmpty) return null;
    for (final String candidate in candidates) {
      final Map<String, dynamic>? index = await _tryGet(
        '/api/collections/company_codes/records/${Uri.encodeComponent(candidate)}',
      );
      if (index == null) continue;
      final String companyId = (index['companyId'] as String?) ?? '';
      if (companyId.isEmpty) continue;
      final String name = (index['name'] as String?) ?? '업체';
      final CloudCompany? full = await _loadCompany(companyId);
      if (full != null) return full;
      return CloudCompany(
        id: companyId,
        name: name,
        code: candidate,
        ownerName: '',
        createdAt: cloudDateTime(index['created']) ?? DateTime.now(),
      );
    }
    return null;
  }

  /// 입력한 코드를 서버에 저장된 표기 후보로 바꿉니다. (예: site1234 → SITE-1234)
  static List<String> companyCodeCandidates(String raw) {
    final String compact = raw.replaceAll(RegExp(r'[\s-]'), '').toUpperCase();
    if (!RegExp(r'^SITE\d{4}$').hasMatch(compact)) {
      final String plain = raw.replaceAll(RegExp(r'\s'), '').toUpperCase();
      return plain.isEmpty ? const <String>[] : <String>[plain];
    }
    return <String>['SITE-${compact.substring(4)}'];
  }

  /// 중복 없는 SITE-XXXX 코드 발급 (공개 읽기 색인으로 중복 확인)
  Future<String> _uniqueCompanyCode() async {
    final Random random = Random();
    for (int attempt = 0; attempt < 40; attempt++) {
      final String code = 'SITE-${1000 + random.nextInt(9000)}';
      final Map<String, dynamic>? taken = await _tryGet(
        '/api/collections/company_codes/records/${Uri.encodeComponent(code)}',
      );
      if (taken == null) return code;
    }
    throw const CloudException(
      'code-exhausted',
      '업체 코드를 발급하지 못했습니다. 잠시 후 다시 시도해 주세요.',
    );
  }

  // ── 실시간 구독 ───────────────────────────────────────────────────────────

  /// 업체 하나의 자료(직원 · 현장 · 출근 · 일지)를 실시간으로 구독합니다.
  /// 돌려주는 구독을 로그아웃할 때 취소하면 됩니다.
  List<StreamSubscription<dynamic>> listenCompany({
    required String companyId,
    required void Function(List<Map<String, dynamic>> rows) onUsers,
    required void Function(List<Map<String, dynamic>> rows) onProjects,
    required void Function(List<Map<String, dynamic>> rows) onAttendance,
    required void Function(List<Map<String, dynamic>> rows) onDailyLogs,
    void Function(Map<String, dynamic> data)? onSelfAccount,
    void Function(Object error)? onError,
  }) {
    final _CompanyFeed feed = _CompanyFeed(
      backend: this,
      companyId: companyId,
      onUsers: onUsers,
      onProjects: onProjects,
      onAttendance: onAttendance,
      onDailyLogs: onDailyLogs,
      onSelfAccount: onSelfAccount,
      onError: onError,
    );
    feed.start();
    return <StreamSubscription<dynamic>>[feed.subscription];
  }

  /// 직원의 관리자 권한을 켜고 끕니다 — users.hasAdminAccess 만 바꿉니다.
  Future<void> setAdminAccess({
    required String uid,
    required bool hasAdminAccess,
  }) async {
    if (uid.isEmpty) {
      throw const CloudException(
          'missing-uid', '권한을 바꿀 직원 계정을 찾지 못했습니다.');
    }
    await _api(
      'PATCH',
      '/api/collections/users/records/$uid',
      body: <String, dynamic>{'hasAdminAccess': hasAdminAccess},
    );
  }

  // ── 쓰기 ───────────────────────────────────────────────────────────────────

  Future<void> saveProject({
    required String companyId,
    required String projectId,
    required Map<String, dynamic> data,
  }) async {
    final Map<String, dynamic> body = <String, dynamic>{
      'companyId': companyId,
      ..._cleanData(data),
    };
    await _saveRecord('projects', projectId, body);
  }

  Future<void> saveAttendance({
    required String companyId,
    required String recordId,
    required String employeeName,
    required DateTime checkIn,
  }) async {
    await _saveRecord('attendance', recordId, <String, dynamic>{
      'companyId': companyId,
      'employeeName': employeeName,
      'checkIn': _dateValue(checkIn),
    });
  }

  Future<void> deleteAttendance({
    required String companyId,
    required String recordId,
  }) async {
    await _api(
      'DELETE',
      '/api/collections/attendance/records/${Uri.encodeComponent(recordId)}',
    );
  }

  Future<void> saveDailyLog({
    required String companyId,
    required String logId,
    required Map<String, dynamic> data,
  }) async {
    final Map<String, dynamic> body = <String, dynamic>{
      'companyId': companyId,
      ..._cleanData(data),
    };
    await _saveRecord('daily_logs', logId, body);
  }

  /// 현장 일지 사진을 실제 이미지 파일로 올리고, 일지 문서(메타데이터)를 씁니다.
  ///
  /// · 사진은 daily_logs.photoFiles (다중 파일 · 장당 20MB) 에 올립니다.
  /// · 일지 문서에는 photoCount · photos(설명) 같은 메타데이터만 둡니다.
  /// · 사진 저장에 실패하면 방금 만든 일지를 되돌리고 한국어 안내를 답니다.
  Future<void> saveDailyLogWithPhotos({
    required String companyId,
    required String logId,
    required Map<String, dynamic> data,
    required List<CloudPhotoUpload> photos,
    void Function(int uploadedCount, double currentFileFraction)? onProgress,
  }) async {
    final bool existed = await _recordExists('daily_logs', logId);
    final Map<String, dynamic> body = <String, dynamic>{
      'companyId': companyId,
      ..._cleanData(data),
    };
    await _saveRecord('daily_logs', logId, body);

    try {
      for (int i = 0; i < photos.length; i++) {
        final CloudPhotoUpload photo = photos[i];
        await _uploadPhoto(logId, photo);
        onProgress?.call(i + 1, 0);
      }
      onProgress?.call(photos.length, 1);
    } catch (error) {
      // 일지를 쓰지 못했으면 올리던 사진도 되돌립니다.
      if (!existed) {
        try {
          await deleteDailyLog(companyId: companyId, logId: logId);
        } catch (_) {
          // 정리 실패는 무시 — 원래 오류를 알립니다.
        }
      }
      throw _photoCloudException(error);
    }
  }

  /// 일지 하나의 사진들을 내려받아 `order` 순서로 돌려줍니다.
  Future<List<CloudLogPhoto>> loadLogPhotos({
    required String companyId,
    required String logId,
  }) async {
    try {
      final Map<String, dynamic>? record = await _tryGet(
        '/api/collections/daily_logs/records/${Uri.encodeComponent(logId)}',
      );
      if (record == null) return const <CloudLogPhoto>[];
      final List<String> files = _stringList(record['photoFiles']);
      if (files.isEmpty) return const <CloudLogPhoto>[];
      final List<Map<String, dynamic>> meta = _mapList(record['photos']);
      final List<CloudLogPhoto> photos = <CloudLogPhoto>[];
      for (int i = 0; i < files.length; i++) {
        final String fileName = files[i];
        final Uint8List bytes = await _downloadFile(logId, fileName);
        if (bytes.isEmpty) continue;
        final Map<String, dynamic>? m = i < meta.length ? meta[i] : null;
        photos.add(
          CloudLogPhoto(
            id: (m?['id'] as String?)?.isNotEmpty == true
                ? m!['id'] as String
                : _photoIdFromFileName(fileName),
            label: (m?['caption'] as String?) ?? '',
            order: (m?['paletteIndex'] as num?)?.toInt() ?? i,
            bytes: bytes,
          ),
        );
      }
      return photos;
    } catch (error) {
      throw _photoCloudException(error);
    }
  }

  /// 일지 하나의 사진 파일을 모두 지웁니다. (일지 삭제 · 다시 저장할 때)
  Future<void> deleteLogPhotos({
    required String companyId,
    required String logId,
  }) async {
    try {
      await _api(
        'PATCH',
        '/api/collections/daily_logs/records/${Uri.encodeComponent(logId)}',
        body: <String, dynamic>{'photoFiles': <String>[]},
      );
    } catch (_) {
      // 일지가 이미 없으면 지울 사진도 없습니다.
    }
  }

  /// 일지에서 뺀 사진 몇 장의 파일만 지웁니다. (일지 수정)
  Future<void> deleteLogPhotosByIds({
    required String companyId,
    required String logId,
    required List<String> photoIds,
  }) async {
    if (photoIds.isEmpty) return;
    final Map<String, dynamic>? record = await _tryGet(
      '/api/collections/daily_logs/records/${Uri.encodeComponent(logId)}',
    );
    if (record == null) return;
    final List<String> files = _stringList(record['photoFiles']);
    final List<Map<String, dynamic>> meta = _mapList(record['photos']);
    final List<String> keep = <String>[];
    for (int i = 0; i < files.length; i++) {
      final String fileName = files[i];
      String? matched;
      for (final Map<String, dynamic> item in meta) {
        final Object? id = item['id'];
        if (id is String && id.isNotEmpty && _fileNameMatchesId(fileName, id)) {
          matched = id;
          break;
        }
      }
      if (matched == null && i < meta.length && meta[i]['id'] is String) {
        matched = meta[i]['id'] as String; // 이름으로 못 찾으면 순서로 짐작
      }
      if (matched == null || !photoIds.contains(matched)) keep.add(fileName);
    }
    if (keep.length == files.length) return;
    await _api(
      'PATCH',
      '/api/collections/daily_logs/records/${Uri.encodeComponent(logId)}',
      body: <String, dynamic>{'photoFiles': keep},
    );
  }

  /// 현장 일지 한 건을 지웁니다 — 파일도 함께 지워집니다.
  Future<void> deleteDailyLog({
    required String companyId,
    required String logId,
  }) async {
    await _api(
      'DELETE',
      '/api/collections/daily_logs/records/${Uri.encodeComponent(logId)}',
    );
  }

  // ── 레코드 저장 도우미 ────────────────────────────────────────────────────

  /// 있으면 PATCH, 없으면 POST (id 를 그대로 유지합니다)
  Future<Map<String, dynamic>> _saveRecord(
    String collection,
    String recordId,
    Map<String, dynamic> body,
  ) async {
    final String path = '/api/collections/$collection/records';
    final String id = Uri.encodeComponent(recordId);
    try {
      return await _api('PATCH', '$path/$id', body: body);
    } on CloudException catch (error) {
      if (error.code != 'not-found') rethrow;
      return _api('POST', path, body: <String, dynamic>{'id': recordId, ...body});
    }
  }

  Future<bool> _recordExists(String collection, String recordId) async {
    final Map<String, dynamic>? found = await _tryGet(
      '/api/collections/$collection/records/${Uri.encodeComponent(recordId)}',
    );
    return found != null;
  }

  Future<void> _uploadPhoto(String logId, CloudPhotoUpload photo) async {
    final http.MultipartRequest request = http.MultipartRequest(
      'PATCH',
      Uri.parse(
        '$_baseUrl/api/collections/daily_logs/records/${Uri.encodeComponent(logId)}',
      ),
    );
    _authorize(request);
    // `photoFiles+` 는 기존 파일을 남기고 뒤에 덧붙입니다.
    request.files.add(
      http.MultipartFile.fromBytes(
        'photoFiles+',
        photo.bytes,
        filename: '${photo.id}.jpg',
      ),
    );
    final http.StreamedResponse response = await request.send();
    final String text = await response.stream.bytesToString();
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw _errorFromResponse(response.statusCode, text);
    }
  }

  Future<Uint8List> _downloadFile(String recordId, String fileName) async {
    final Uri uri = Uri.parse(
      '$_baseUrl/api/files/daily_logs/${Uri.encodeComponent(recordId)}/${Uri.encodeComponent(fileName)}',
    );
    final http.Response response = await _client.get(uri, headers: _headers());
    if (response.statusCode < 200 || response.statusCode >= 300) return Uint8List(0);
    return response.bodyBytes;
  }

  // ── HTTP ───────────────────────────────────────────────────────────────────

  Map<String, String> _headers({bool auth = true}) {
    final Map<String, String> headers = <String, String>{
      'Accept': 'application/json',
    };
    if (auth && _token != null) headers['Authorization'] = _token!;
    return headers;
  }

  void _authorize(http.BaseRequest request) {
    if (_token != null) request.headers['Authorization'] = _token!;
    request.headers['Accept'] = 'application/json';
  }

  Future<Map<String, dynamic>> _api(
    String method,
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? query,
    bool auth = true,
  }) async {
    Uri uri = Uri.parse('$_baseUrl$path');
    if (query != null && query.isNotEmpty) {
      uri = uri.replace(queryParameters: <String, String>{
        ...uri.queryParameters,
        ...query,
      });
    }
    final Map<String, String> headers = _headers(auth: auth);
    http.Response response;
    try {
      switch (method) {
        case 'GET':
          response = await _client.get(uri, headers: headers);
          break;
        case 'POST':
          headers['Content-Type'] = 'application/json';
          response = await _client.post(uri,
              headers: headers, body: jsonEncode(body ?? <String, dynamic>{}));
          break;
        case 'PATCH':
          headers['Content-Type'] = 'application/json';
          response = await _client.patch(uri,
              headers: headers, body: jsonEncode(body ?? <String, dynamic>{}));
          break;
        case 'DELETE':
          response = await _client.delete(uri, headers: headers);
          break;
        default:
          throw const CloudException('method-not-allowed', '지원하지 않는 요청입니다.');
      }
    } catch (error) {
      if (error is CloudException) rethrow;
      throw const CloudException(
        'network-request-failed',
        '서버에 연결하지 못했습니다. 네트워크를 확인한 뒤 다시 시도해 주세요.',
      );
    }
    final String text = utf8.decode(response.bodyBytes, allowMalformed: true);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw _errorFromResponse(response.statusCode, text);
    }
    if (text.isEmpty) return <String, dynamic>{};
    try {
      final Object? decoded = jsonDecode(text);
      if (decoded is Map<String, dynamic>) return decoded;
      return <String, dynamic>{'data': decoded};
    } catch (_) {
      return <String, dynamic>{};
    }
  }

  /// 없으면 null — 404 는 오류로 보지 않는 조회
  Future<Map<String, dynamic>?> _tryGet(String path) async {
    try {
      return await _api('GET', path);
    } on CloudException catch (error) {
      if (error.code == 'not-found' || error.code == 'forbidden') return null;
      rethrow;
    }
  }

  CloudException _errorFromResponse(int status, String text) {
    String message = '';
    String code = '';
    try {
      final Object? decoded = jsonDecode(text);
      if (decoded is Map) {
        message = (decoded['message'] as String?) ?? '';
        final Object? data = decoded['data'];
        if (data is Map && data.isNotEmpty) {
          final Object? first = data.values.first;
          if (first is Map && first['code'] is String) {
            code = first['code'] as String;
          }
        }
      }
    } catch (_) {
      // 본문이 JSON 이 아니면 상태 코드로만 안내합니다.
    }
    final String mapped = switch (status) {
      400 => code == 'validation_invalid_credentials' ||
              code == 'validation_required' && message.toLowerCase().contains('auth')
          ? 'invalid-credential'
          : 'invalid-request',
      401 => 'unauthorized',
      403 => 'forbidden',
      404 => 'not-found',
      429 => 'too-many-requests',
      >= 500 => 'server-error',
      _ => 'unknown',
    };
    return CloudException(mapped, friendlyFirestoreError(CloudException(mapped, message)));
  }

  // ── 변환 ───────────────────────────────────────────────────────────────────

  CloudAccount _accountFromRecord(Map<String, dynamic> data) {
    return CloudAccount(
      uid: (data['id'] as String?) ?? '',
      email: (data['email'] as String?) ?? '',
      name: (data['name'] as String?) ?? '이름 없음',
      role: (data['role'] as String?) ?? '',
      companyId: (data['companyId'] as String?) ?? '',
      jobTitle: (data['jobTitle'] as String?) ?? '',
      hasAdminAccess: data['hasAdminAccess'] == true,
    );
  }

  CloudCompany _companyFromRecord(Map<String, dynamic> data) {
    return CloudCompany(
      id: (data['id'] as String?) ?? '',
      name: (data['name'] as String?) ?? '업체',
      code: (data['code'] as String?) ?? '',
      ownerName: (data['ownerName'] as String?) ?? '',
      createdAt: cloudDateTime(data['createdAt']) ??
          cloudDateTime(data['created']) ??
          DateTime.now(),
      businessNumber: (data['businessNumber'] as String?) ?? '',
    );
  }

  GoogleAuthUser _googleUserFromRecord(Map<String, dynamic> data) {
    return GoogleAuthUser(
      uid: (data['id'] as String?) ?? '',
      email: ((data['email'] as String?) ?? '').trim(),
      displayName: ((data['name'] as String?) ?? '').trim(),
    );
  }

  static Map<String, dynamic> _cleanData(Map<String, dynamic> data) {
    final Map<String, dynamic> out = <String, dynamic>{};
    data.forEach((String key, dynamic value) {
      if (key == 'id') return;
      out[key] = _encodeValue(value);
    });
    return out;
  }

  static dynamic _encodeValue(dynamic value) {
    if (value is DateTime) return _dateValue(value);
    if (value is List) {
      return <dynamic>[for (final dynamic item in value) _encodeValue(item)];
    }
    if (value is Map) {
      return <String, dynamic>{
        for (final MapEntry<dynamic, dynamic> entry in value.entries)
          entry.key.toString(): _encodeValue(entry.value),
      };
    }
    return value;
  }

  /// PocketBase 날짜 형식 (2026-12-03 15:00:00.000Z)
  static String _dateValue(DateTime value) =>
      value.toUtc().toIso8601String().replaceFirst('T', ' ');

  static List<String> _stringList(Object? value) {
    if (value is List) {
      return <String>[
        for (final Object? item in value)
          if (item is String && item.isNotEmpty) item,
      ];
    }
    return const <String>[];
  }

  static List<Map<String, dynamic>> _mapList(Object? value) {
    if (value is List) {
      return <Map<String, dynamic>>[
        for (final Object? item in value)
          if (item is Map) Map<String, dynamic>.from(item),
      ];
    }
    return const <Map<String, dynamic>>[];
  }

  /// 파일 이름(레코드id_사진id.jpg) → 사진 id
  static String _photoIdFromFileName(String fileName) =>
      photoIdFromFileName(fileName);

  /// 파일 이름이 그 사진 id 로 올린 파일인지 (- 와 _ 표기 차이를 흡수)
  static bool _fileNameMatchesId(String fileName, String photoId) {
    final String file = photoIdFromFileName(fileName).toLowerCase();
    final String id = photoId.toLowerCase().replaceAll('-', '_');
    if (file.isEmpty || id.isEmpty) return false;
    return file == id || file.startsWith(id) || file.contains(id);
  }


  CloudException _photoCloudException(Object error) {
    if (error is CloudException) return error;
    return CloudException('photo-save-failed', friendlyPhotoError(error));
  }

  String _appRedirectUrl() {
    final String href = platform.currentHref();
    if (href.isEmpty) return kWebAppUrl;
    final Uri? uri = Uri.tryParse(href);
    if (uri == null) return kWebAppUrl;
    // 쿼리 · 조각을 뺀 주소. Uri.replace(query: '') 는 끝에 '?' 를 남겨
    // Google 승인된 리디렉션 URI 와 한 글자라도 달라지므로 직접 만듭니다.
    return Uri(
      scheme: uri.scheme,
      host: uri.host,
      port: uri.hasPort ? uri.port : null,
      path: uri.path,
    ).toString();
  }
}

// -----------------------------------------------------------------------------
// 업체 자료 실시간 피드
// -----------------------------------------------------------------------------

class _CompanyFeed {
  _CompanyFeed({
    required this.backend,
    required this.companyId,
    required this.onUsers,
    required this.onProjects,
    required this.onAttendance,
    required this.onDailyLogs,
    required this.onSelfAccount,
    required this.onError,
  });

  final CloudBackend backend;
  final String companyId;
  final void Function(List<Map<String, dynamic>> rows) onUsers;
  final void Function(List<Map<String, dynamic>> rows) onProjects;
  final void Function(List<Map<String, dynamic>> rows) onAttendance;
  final void Function(List<Map<String, dynamic>> rows) onDailyLogs;
  final void Function(Map<String, dynamic> data)? onSelfAccount;
  final void Function(Object error)? onError;

  late final StreamController<void> _stop =
      StreamController<void>(onCancel: _close);
  Timer? _reloadTimer;
  platform.RealtimeConnection? _connection;
  bool _closed = false;
  bool _reloading = false;
  bool _reloadAgain = false;

  static const List<String> _topics = <String>[
    'users/*',
    'projects/*',
    'attendance/*',
    'daily_logs/*',
  ];

  /// 한 번만 만든 구독 — 취소되면 onCancel(_close) 가 불려 실시간 연결을 닫습니다.
  StreamSubscription<void> get subscription =>
      _subscription ??= _stop.stream.listen((_) {});

  StreamSubscription<void>? _subscription;

  Future<void> start() async {
    subscription; // 구독을 만들어 두어야 취소 시점을 알 수 있습니다.
    await _loadAll();
    _connect();
  }

  void _close() {
    _closed = true;
    _reloadTimer?.cancel();
    _connection?.close();
  }

  void _connect() {
    if (_closed) return;
    _connection = platform.openRealtime(
      '${kPocketBaseUrl}/api/realtime',
      <String>['PB_CONNECT', 'PB_DISCONNECT', ..._topics],
      (String event, String payload) {
        if (event == 'PB_CONNECT') {
          _setSubscriptions(payload);
          return;
        }
        if (event == 'PB_DISCONNECT' || event == 'PB_RECONNECT') {
          _scheduleReload();
          return;
        }
        _scheduleReload();
      },
      () {
        // 끊기면 잠시 뒤 다시 연결합니다.
        if (_closed) return;
        _reloadTimer?.cancel();
        _reloadTimer = Timer(const Duration(seconds: 5), () {
          if (_closed) return;
          _connection?.close();
          _connect();
          _scheduleReload();
        });
      },
    );
  }

  Future<void> _setSubscriptions(String payload) async {
    String clientId = '';
    try {
      final Object? decoded = jsonDecode(payload);
      if (decoded is Map && decoded['clientId'] is String) {
        clientId = decoded['clientId'] as String;
      }
    } catch (_) {}
    if (clientId.isEmpty) return;
    try {
      await backend._api(
        'POST',
        '/api/realtime',
        body: <String, dynamic>{
          'clientId': clientId,
          'subscriptions': _topics,
        },
      );
    } catch (error) {
      onError?.call(error);
    }
  }

  void _scheduleReload() {
    _reloadTimer?.cancel();
    _reloadTimer = Timer(const Duration(milliseconds: 250), () {
      unawaited(_reload());
    });
  }

  Future<void> _reload() async {
    if (_reloading) {
      _reloadAgain = true;
      return;
    }
    _reloading = true;
    try {
      await _loadAll();
    } on Object catch (error) {
      onError?.call(error);
    } finally {
      _reloading = false;
      if (_reloadAgain) {
        _reloadAgain = false;
        _scheduleReload();
      }
    }
  }

  Future<void> _loadAll() async {
    final List<Map<String, dynamic>> users = await _list('users');
    final List<Map<String, dynamic>> projects = await _list('projects');
    final List<Map<String, dynamic>> attendance = await _list('attendance');
    final List<Map<String, dynamic>> logs = await _list('daily_logs');
    if (_closed) return;
    onUsers(users);
    onProjects(projects);
    onAttendance(attendance);
    onDailyLogs(logs);
    final void Function(Map<String, dynamic> data)? self = onSelfAccount;
    final String? selfId = backend.currentUid;
    if (self != null && selfId != null) {
      for (final Map<String, dynamic> row in users) {
        if (row['id'] == selfId) {
          self(row);
          break;
        }
      }
    }
  }

  Future<List<Map<String, dynamic>>> _list(String collection) async {
    final Map<String, dynamic> data = await backend._api(
      'GET',
      '/api/collections/$collection/records',
      query: <String, String>{
        'perPage': '500',
        'filter': 'companyId="$companyId"',
        'skipTotal': '1',
      },
    );
    final Object? items = data['items'];
    if (items is! List) return <Map<String, dynamic>>[];
    return <Map<String, dynamic>>[
      for (final Object? item in items)
        if (item is Map) Map<String, dynamic>.from(item),
    ];
  }
}

// -----------------------------------------------------------------------------
// 오류 문구 (한국어)
// -----------------------------------------------------------------------------

/// PocketBase 파일 이름(`사진id_랜덤.jpg`) → 사진 id 에 가까운 이름
///
/// PocketBase 는 올린 파일을 `사진id_랜덤문자.jpg` 로 저장하고, id 의 '-' 는
/// '_' 로 바꿉니다. 그래서 여기서는 끝의 랜덤 꼬리만 떼어 냅니다.
String photoIdFromFileName(String fileName) {
  String name = fileName;
  final int slash = name.lastIndexOf('/');
  if (slash >= 0) name = name.substring(slash + 1);
  final int dot = name.lastIndexOf('.');
  if (dot > 0) name = name.substring(0, dot);
  final RegExp suffix = RegExp(r'_[a-z0-9]{6,}$');
  name = name.replaceFirst(suffix, '');
  return name;
}

/// 서버 날짜 값(ISO 문자열 · 밀리초)을 DateTime 으로 바꿉니다.
DateTime? cloudDateTime(Object? value) {
  if (value is DateTime) return value;
  if (value is String) return DateTime.tryParse(value);
  if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
  return null;
}

/// 로그인 오류 코드 → 화면에 보여 줄 한국어 안내
String friendlyAuthError(String code) {
  switch (code) {
    case 'invalid-email':
      return '이메일 형식이 올바르지 않습니다. 예: you@example.com';
    case 'missing-email':
      return '이메일을 입력해 주세요.';
    case 'email-already-in-use':
      return '이미 가입된 이메일입니다. 로그인하거나 다른 이메일로 가입해 주세요.';
    case 'weak-password':
      return '비밀번호는 8자 이상이어야 합니다.';
    case 'invalid-credential':
    case 'validation_invalid_credentials':
      return '이메일 또는 비밀번호가 올바르지 않습니다.';
    case 'unauthorized':
    case 'forbidden':
      return '로그인이 만료되었습니다. 다시 로그인해 주세요.';
    case 'too-many-requests':
      return '시도가 너무 많습니다. 잠시 후 다시 시도해 주세요.';
    case 'network-request-failed':
      return '네트워크 연결을 확인한 뒤 다시 시도해 주세요.';
    case 'google-not-configured':
      return 'Google 로그인이 아직 설정되지 않았습니다. 이메일로 로그인해 주세요.';
    case 'google-sign-in-failed':
      return 'Google 로그인을 시작하지 못했습니다. 잠시 후 다시 시도해 주세요.';
    case 'oauth-state-mismatch':
      return 'Google 로그인 확인 값이 맞지 않습니다. 다시 시도해 주세요.';
    default:
      return '로그인 처리 중 문제가 생겼습니다. ($code)';
  }
}

/// 사진 저장 오류 → 한국어 안내
String friendlyPhotoError(Object error) {
  if (error is CloudException) {
    switch (error.code) {
      case 'forbidden':
        return '사진을 저장할 권한이 없습니다. 업체 소속 계정으로 로그인했는지 확인해 주세요.';
      case 'network-request-failed':
        return '서버에 연결하지 못해 사진을 저장하지 못했습니다. 네트워크를 확인한 뒤 다시 시도해 주세요.';
      case 'too-many-requests':
        return '요청이 너무 많습니다. 잠시 후 다시 시도해 주세요.';
      case 'server-error':
        return '서버에서 사진을 저장하지 못했습니다. 잠시 후 다시 시도해 주세요.';
      case 'invalid-request':
        return '사진이 서버가 받을 수 있는 크기(장당 20MB)를 넘었습니다. 사진을 조금 작게 줄여 다시 시도해 주세요.';
      default:
        return error.message;
    }
  }
  return '사진을 저장하지 못했습니다. 잠시 후 다시 시도해 주세요.';
}

/// 서버 오류 → 한국어 안내
String friendlyFirestoreError(Object error) {
  if (error is CloudException) {
    switch (error.code) {
      case 'permission-denied':
      case 'forbidden':
        return '데이터 접근 권한이 없습니다. 같은 업체 계정으로 로그인했는지 확인해 주세요.';
      case 'network-request-failed':
        return '서버에 연결하지 못했습니다. 네트워크를 확인한 뒤 다시 시도해 주세요.';
      case 'not-found':
        return '요청한 자료를 찾을 수 없습니다.';
      case 'too-many-requests':
        return '요청이 너무 많습니다. 잠시 후 다시 시도해 주세요.';
      case 'unauthorized':
        return '로그인이 만료되었습니다. 다시 로그인해 주세요.';
      case 'server-error':
        return '서버에 문제가 생겼습니다. 잠시 후 다시 시도해 주세요.';
      case 'invalid-credential':
        return '이메일 또는 비밀번호가 올바르지 않습니다.';
      case 'invalid-request':
        return error.message.isNotEmpty
            ? error.message
            : '요청 내용이 올바르지 않습니다. 다시 시도해 주세요.';
      default:
        return error.message.isNotEmpty ? error.message : '데이터 처리 중 문제가 생겼습니다.';
    }
  }
  return '데이터 처리 중 문제가 생겼습니다.';
}
