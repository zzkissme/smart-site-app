// =============================================================================
//  Firebase 연동 백엔드 — Auth(로그인) + Firestore(실시간 데이터)
// =============================================================================
//
//  이 파일만 Firebase 패키지를 직접 씁니다. 화면 코드(lib/main.dart)는
//  CloudBackend 를 통해서만 Firebase 를 만지므로,
//    - 웹 실행: main() 에서 CloudBackend.initialize() 후 AppState 에 넘김
//    - 위젯 테스트: CloudBackend 없이 AppState 를 만들어 인메모리로 동작
//  두 경우를 같은 화면 코드로 다룰 수 있습니다.
//
//  Firestore 구조
//    company_codes/{code}                   업체 코드 → 업체 색인 (공개 읽기 · 이름만)
//    companies/{companyId}                  업체 (name, code, ownerName, businessNumber, createdAt)
//    users/{uid}                            계정 (email, name, role, companyId, jobTitle)
//    companies/{companyId}/projects/{id}     현장
//    companies/{companyId}/attendance/{id}   출근 기록
//    companies/{companyId}/daily_logs/{id}   현장 일지 (사진은 메타데이터만)
//    companies/{companyId}/daily_logs/{logId}/photos/{photoId}
//                                           사진 1장 = 문서 1개
//                                           { base64, label, order, createdAt }
//
//  무료 Firebase(Spark) 요금제는 Cloud Storage 를 쓸 수 없어서(firebase_storage
//  제거) 사진 데이터를 Firestore 문서에 base64 문자열로 저장합니다. Firestore
//  문서 하나는 1MB 를 넘을 수 없으므로, 사진 한 장은 압축해 약 250KB 이하로
//  만들고(lib/photo_codec.dart) 사진마다 문서를 따로 만들어 일지 문서는 가볍게
//  둡니다. 일지 문서에는 photoCount · photoLabels 같은 메타데이터만 남습니다.
// =============================================================================

import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import 'firebase_options.dart';

// -----------------------------------------------------------------------------
// 결과 타입
// -----------------------------------------------------------------------------

/// Firebase 쪽에서 생긴 오류 — [message] 는 화면에 그대로 보여 줄 한국어 문구입니다.
class CloudException implements Exception {
  const CloudException(this.code, this.message);

  final String code;
  final String message;

  @override
  String toString() => 'CloudException($code): $message';
}

/// Firestore `companies/{id}` 한 건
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

/// Firestore `users/{uid}` 한 건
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

  /// 사업자가 직원에게 준 관리자 권한 (users/{uid}.hasAdminAccess)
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

/// Google 로그인으로 확인된 계정 — Firestore `users/{uid}` 문서를 읽기 전 단계입니다.
///
/// 처음 로그인한 Google 계정은 이 정보만으로 `가입 마무리` 화면을 채우고,
/// 이미 가입한 계정이면 이 uid 로 `users/{uid}` 문서를 찾아 바로 들어갑니다.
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
///
/// 실제 웹 실행에서는 [CloudBackend] 가 이 역할을 하고,
/// 위젯 테스트에서는 가짜 구현을 넘겨 Firebase 없이 화면 흐름을 확인합니다.
abstract class GoogleAuthClient {
  /// Google 로그인 창(팝업)을 엽니다.
  /// · 성공하면 Google 계정 정보
  /// · 사용자가 창을 닫으면 null
  /// · 팝업이 차단되면 리디렉션 방식으로 넘어가며 null
  /// · 실패하면 [CloudException]
  Future<GoogleAuthUser?> signInWithGoogle();

  /// 리디렉션 방식으로 돌아온 로그인 결과 (없으면 null)
  Future<GoogleAuthUser?> takeGoogleRedirectResult();
}

/// 일지에 저장할 사진 한 장 — 화면에서 고르고 압축까지 끝난 JPEG 바이트.
///
/// Firestore `photos` 서브컬렉션 문서로는
/// `{ base64, label, order, createdAt }` 으로 저장됩니다.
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

  Map<String, dynamic> toMap() => <String, dynamic>{
        'base64': base64Encode(bytes),
        'label': label,
        'order': order,
        'createdAt': Timestamp.fromDate(createdAt ?? DateTime.now()),
      };
}

/// Firestore `daily_logs/{logId}/photos/{photoId}` 문서 한 개
class CloudLogPhoto {
  const CloudLogPhoto({
    required this.id,
    required this.label,
    required this.order,
    required this.base64,
    this.createdAt,
  });

  final String id;

  /// 사진 설명 (일지 화면의 캐션 = label)
  final String label;
  final int order;
  final String base64;
  final DateTime? createdAt;

  /// base64 문자열을 실제 사진 바이트로 돌려줍니다. (깨져 있으면 빈 값)
  Uint8List get bytes {
    try {
      return base64Decode(base64);
    } catch (_) {
      return Uint8List(0);
    }
  }

  static CloudLogPhoto? fromMap(String id, Map<String, dynamic> data) {
    final Object? raw = data['base64'];
    if (raw is! String || raw.isEmpty) return null;
    return CloudLogPhoto(
      id: id,
      label: (data['label'] as String?) ?? '',
      order: (data['order'] as num?)?.toInt() ?? 0,
      base64: raw,
      createdAt: cloudDateTime(data['createdAt']),
    );
  }
}

// -----------------------------------------------------------------------------
// 백엔드
// -----------------------------------------------------------------------------

class CloudBackend implements GoogleAuthClient {
  CloudBackend({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  /// Firebase 앱 초기화 후 백엔드를 만듭니다. (main 에서 한 번)
  static Future<CloudBackend> initialize() async {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
    }
    return CloudBackend();
  }

  // ── 세션 ───────────────────────────────────────────────────────────────────

  /// 지금 로그인되어 있는 Firebase 사용자 uid (없으면 null)
  String? get currentUid => _auth.currentUser?.uid;

  String? get currentEmail => _auth.currentUser?.email;

  /// 로그인 상태 변화 (새 탭에서 로그아웃하는 경우 등)
  Stream<String?> authUidChanges() =>
      _auth.authStateChanges().map((User? user) => user?.uid);

  Future<void> signOut() async {
    await _auth.signOut();
  }

  /// 이메일 · 비밀번호 로그인
  Future<CloudSession> signIn({
    required String email,
    required String password,
  }) async {
    try {
      await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      return await _loadSignedInSession();
    } on FirebaseAuthException catch (error) {
      throw CloudException(error.code, friendlyAuthError(error.code));
    }
  }

  /// 앱을 새로 열었을 때(새로고침 포함) 이미 로그인된 사용자의 자료를 다시 읽습니다.
  /// 로그인된 사용자가 없으면 null.
  Future<CloudSession?> restoreSession() async {
    if (_auth.currentUser == null) return null;
    return _loadSignedInSession();
  }

  Future<CloudSession> _loadSignedInSession() async {
    final User? user = _auth.currentUser;
    if (user == null) {
      throw const CloudException('not-signed-in', '로그인이 필요합니다.');
    }
    final CloudAccount? account = await _loadAccount(user.uid);
    if (account == null) {
      await _auth.signOut();
      throw const CloudException(
        'account-doc-missing',
        '계정 정보를 찾을 수 없습니다. 다시 가입해 주세요.',
      );
    }
    final CloudCompany? company = await _loadCompany(account.companyId);
    if (company == null) {
      await _auth.signOut();
      throw const CloudException(
        'company-doc-missing',
        '업체 정보를 찾을 수 없습니다. 사업자에게 업체 코드를 확인해 주세요.',
      );
    }
    return CloudSession(account: account, company: company);
  }

  Future<CloudAccount?> _loadAccount(String uid) async {
    final DocumentSnapshot<Map<String, dynamic>> snapshot =
        await _db.collection('users').doc(uid).get();
    final Map<String, dynamic>? data = snapshot.data();
    if (data == null) return null;
    return _accountFromMap(uid, data);
  }

  Future<CloudCompany?> _loadCompany(String companyId) async {
    final DocumentSnapshot<Map<String, dynamic>> snapshot =
        await _db.collection('companies').doc(companyId).get();
    final Map<String, dynamic>? data = snapshot.data();
    if (data == null) return null;
    return _companyFromMap(companyId, data);
  }

  // ── Google 로그인 ───────────────────────────────────────────────────────────

  /// Google 계정으로 로그인합니다. (팝업 우선, 팝업이 막히면 리디렉션)
  ///
  /// 돌려주는 값
  /// · [GoogleAuthUser] — 인증 성공 (아직 Firestore 문서는 확인 전)
  /// · null — 사용자가 창을 닫았거나, 리디렉션 방식으로 페이지를 이동하는 중
  @override
  Future<GoogleAuthUser?> signInWithGoogle() async {
    final GoogleAuthProvider provider = GoogleAuthProvider();
    // 매번 계정 선택 화면을 띄워, 다른 Google 계정으로도 들어올 수 있게 합니다.
    provider.setCustomParameters(<String, String>{'prompt': 'select_account'});
    try {
      final UserCredential credential = await _auth.signInWithPopup(provider);
      return googleAuthUserFrom(credential.user);
    } on FirebaseAuthException catch (error) {
      if (isGooglePopupCancelled(error.code)) return null;
      if (isGooglePopupBlocked(error.code)) {
        // 팝업이 차단된 브라우저 — 페이지를 이동하는 리디렉션 방식으로 다시 시도합니다.
        // (결과는 새로 열린 화면의 [takeGoogleRedirectResult] 가 받습니다)
        try {
          await _auth.signInWithRedirect(provider);
          return null;
        } on FirebaseAuthException catch (redirectError) {
          throw CloudException(
            redirectError.code,
            friendlyAuthError(redirectError.code),
          );
        }
      }
      throw CloudException(error.code, friendlyAuthError(error.code));
    } catch (error) {
      throw CloudException(
        'google-sign-in-failed',
        friendlyAuthError('google-sign-in-failed'),
      );
    }
  }

  /// 리디렉션 방식으로 돌아왔을 때의 Google 로그인 결과.
  /// (페이지를 새로 연 직후 한 번만 부르면 됩니다)
  @override
  Future<GoogleAuthUser?> takeGoogleRedirectResult() async {
    try {
      final UserCredential credential = await _auth.getRedirectResult();
      return googleAuthUserFrom(credential.user);
    } on FirebaseAuthException catch (error) {
      if (isGooglePopupCancelled(error.code)) return null;
      throw CloudException(error.code, friendlyAuthError(error.code));
    } catch (error) {
      throw CloudException(
        'google-sign-in-failed',
        friendlyAuthError('google-sign-in-failed'),
      );
    }
  }

  /// Google 인증이 끝난 뒤, `users/{uid}` 문서로 세션을 만듭니다.
  ///
  /// 문서가 아직 없으면 null 을 돌려주고 **로그아웃하지 않습니다** —
  /// 화면은 이때 `Google 가입 마무리` 로 넘어가 업체 · 역할을 받습니다.
  Future<CloudSession?> loadGoogleSession() async {
    final User? user = _auth.currentUser;
    if (user == null) {
      throw const CloudException(
        'not-signed-in',
        'Google 로그인이 끝나지 않았습니다. 다시 시도해 주세요.',
      );
    }
    final CloudAccount? account = await _loadAccount(user.uid);
    if (account == null) return null;
    final CloudCompany? company = await _loadCompany(account.companyId);
    if (company == null) {
      await _auth.signOut();
      throw const CloudException(
        'company-doc-missing',
        '업체 정보를 찾을 수 없습니다. 사업자에게 업체 코드를 확인해 주세요.',
      );
    }
    return CloudSession(account: account, company: company);
  }

  /// Google 가입 마무리 — 사업자(관리자).
  ///
  /// 이미 Google 로그인된 계정에 업체 문서(고유 업체 코드) + users/{uid} 를
  /// 한 번에(batch) 씁니다. 둘 중 하나만 남는 경우가 없습니다.
  Future<CloudSession> completeGoogleSignUpOwner({
    required String companyName,
    required String name,
    String businessNumber = '',
  }) async {
    final User user = _requireGoogleUser();
    final String company = companyName.trim();
    if (company.isEmpty) {
      throw const CloudException('missing-company', '회사명을 입력해 주세요.');
    }
    final String ownerName = name.trim().isEmpty
        ? (user.displayName?.trim().isNotEmpty == true
            ? user.displayName!.trim()
            : '사업자')
        : name.trim();
    final String email = (user.email ?? '').trim();
    if (email.isEmpty) {
      throw const CloudException(
        'missing-email',
        'Google 계정의 이메일을 읽지 못했습니다. 다른 계정으로 시도해 주세요.',
      );
    }

    try {
      final String code = await _uniqueCompanyCode();
      final DateTime now = DateTime.now();
      final DocumentReference<Map<String, dynamic>> companyRef =
          _db.collection('companies').doc();
      final WriteBatch batch = _db.batch();
      batch.set(companyRef, <String, dynamic>{
        'name': company,
        'code': code,
        'ownerName': ownerName,
        'ownerUid': user.uid,
        'businessNumber': businessNumber,
        'createdAt': Timestamp.fromDate(now),
      });
      batch.set(_db.collection('users').doc(user.uid), <String, dynamic>{
        'uid': user.uid,
        'email': email,
        'name': ownerName,
        'role': 'owner',
        'companyId': companyRef.id,
        'jobTitle': '',
        'hasAdminAccess': true,
        'signInProvider': 'google',
        if (user.photoURL != null) 'photoUrl': user.photoURL,
        'createdAt': Timestamp.fromDate(now),
      });
      // 직원이 업체 코드로 업체를 찾을 때 쓰는 공개 색인 (이름만 담습니다)
      batch.set(_db.collection('company_codes').doc(code), <String, dynamic>{
        'companyId': companyRef.id,
        'name': company,
        'createdAt': Timestamp.fromDate(now),
      });
      await batch.commit();
      return CloudSession(
        account: CloudAccount(
          uid: user.uid,
          email: email,
          name: ownerName,
          role: 'owner',
          companyId: companyRef.id,
          hasAdminAccess: true,
        ),
        company: CloudCompany(
          id: companyRef.id,
          name: company,
          code: code,
          ownerName: ownerName,
          createdAt: now,
          businessNumber: businessNumber,
        ),
      );
    } catch (error) {
      if (error is CloudException) rethrow;
      throw CloudException('firestore-failed', friendlyFirestoreError(error));
    }
  }

  /// Google 가입 마무리 — 직원. 업체 코드로 업체를 찾고 users/{uid} 를 씁니다.
  Future<CloudSession> completeGoogleSignUpEmployee({
    required String code,
    required String name,
    required String jobTitle,
  }) async {
    final User user = _requireGoogleUser();
    final String employeeName = name.trim();
    if (employeeName.isEmpty) {
      throw const CloudException('missing-name', '이름을 입력해 주세요.');
    }
    final String email = (user.email ?? '').trim();
    if (email.isEmpty) {
      throw const CloudException(
        'missing-email',
        'Google 계정의 이메일을 읽지 못했습니다. 다른 계정으로 시도해 주세요.',
      );
    }
    final CloudCompany? company = await findCompanyByCode(code);
    if (company == null) {
      throw const CloudException(
        'company-not-found',
        '업체 코드를 찾을 수 없습니다. 사업자에게 코드를 확인해 주세요.',
      );
    }

    try {
      await _db.collection('users').doc(user.uid).set(<String, dynamic>{
        'uid': user.uid,
        'email': email,
        'name': employeeName,
        'role': 'employee',
        'companyId': company.id,
        'jobTitle': jobTitle.trim(),
        'hasAdminAccess': false,
        'signInProvider': 'google',
        if (user.photoURL != null) 'photoUrl': user.photoURL,
        'createdAt': Timestamp.fromDate(DateTime.now()),
      });
    } catch (error) {
      throw CloudException('firestore-failed', friendlyFirestoreError(error));
    }

    // 가입 전 미리보기에서는 색인의 이름만 읽었으므로, 가입이 끝난 뒤
    // 업체 문서를 다시 읽어 대표자 이름까지 담은 세션을 돌려줍니다.
    final CloudCompany? joinedCompany = await _loadCompanyQuietly(company.id);

    return CloudSession(
      account: CloudAccount(
        uid: user.uid,
        email: email,
        name: employeeName,
        role: 'employee',
        companyId: company.id,
        jobTitle: jobTitle.trim(),
      ),
      company: joinedCompany ?? company,
    );
  }

  /// Google 인증이 끝난 Firebase 사용자를 확인합니다. (없으면 안내 문구)
  User _requireGoogleUser() {
    final User? user = _auth.currentUser;
    if (user == null) {
      throw const CloudException(
        'not-signed-in',
        'Google 로그인 정보가 만료되었습니다. 다시 로그인해 주세요.',
      );
    }
    return user;
  }

  // ── 회원가입 ───────────────────────────────────────────────────────────────

  /// 사업자 가입 — Auth 계정 → 업체 문서 + 고유 업체 코드 → users/{uid}(role: owner)
  Future<CloudSession> signUpOwner({
    required String companyName,
    required String ownerName,
    required String email,
    required String password,
    String businessNumber = '',
  }) async {
    final UserCredential credential;
    try {
      credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
    } on FirebaseAuthException catch (error) {
      throw CloudException(error.code, friendlyAuthError(error.code));
    }

    final User user = credential.user!;
    try {
      final String code = await _uniqueCompanyCode();
      final DateTime now = DateTime.now();
      final DocumentReference<Map<String, dynamic>> companyRef =
          _db.collection('companies').doc();
      await companyRef.set(<String, dynamic>{
        'name': companyName,
        'code': code,
        'ownerName': ownerName,
        'ownerUid': user.uid,
        'businessNumber': businessNumber,
        'createdAt': Timestamp.fromDate(now),
      });
      await _db.collection('users').doc(user.uid).set(<String, dynamic>{
        'uid': user.uid,
        'email': email.trim(),
        'name': ownerName,
        'role': 'owner',
        'companyId': companyRef.id,
        'jobTitle': '',
        // 사업자는 항상 관리자 화면을 씁니다. (직원 권한 설정 화면의 배지도 이 값을 봅니다)
        'hasAdminAccess': true,
        'createdAt': Timestamp.fromDate(now),
      });
      // 직원이 업체 코드로 업체를 찾을 때 쓰는 공개 색인 (이름만 담습니다)
      await _db.collection('company_codes').doc(code).set(<String, dynamic>{
        'companyId': companyRef.id,
        'name': companyName,
        'createdAt': Timestamp.fromDate(now),
      });
      return CloudSession(
        account: CloudAccount(
          uid: user.uid,
          email: email.trim(),
          name: ownerName,
          role: 'owner',
          companyId: companyRef.id,
          hasAdminAccess: true,
        ),
        company: CloudCompany(
          id: companyRef.id,
          name: companyName,
          code: code,
          ownerName: ownerName,
          createdAt: now,
          businessNumber: businessNumber,
        ),
      );
    } catch (error) {
      // 업체 · 계정 문서를 남기지 못했으면 방금 만든 Auth 계정도 지워
      // 같은 이메일로 다시 가입할 수 있게 합니다.
      try {
        await user.delete();
      } catch (_) {
        // 최근 로그인 요구 등으로 지우지 못하면 그대로 두고 오류만 알립니다.
      }
      if (error is CloudException) rethrow;
      throw CloudException('firestore-failed', friendlyFirestoreError(error));
    }
  }

  /// 직원 가입 — 업체 코드로 업체를 찾고 Auth 계정 + users/{uid}(role: employee)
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

    final UserCredential credential;
    try {
      credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
    } on FirebaseAuthException catch (error) {
      throw CloudException(error.code, friendlyAuthError(error.code));
    }

    final User user = credential.user!;
    try {
      await _db.collection('users').doc(user.uid).set(<String, dynamic>{
        'uid': user.uid,
        'email': email.trim(),
        'name': name,
        'role': 'employee',
        'companyId': company.id,
        'jobTitle': jobTitle,
        // 새로 가입한 직원은 관리자 권한 없이 시작합니다. (사업자가 권한 설정에서 켜 줍니다)
        'hasAdminAccess': false,
        'createdAt': Timestamp.fromDate(DateTime.now()),
      });
    } catch (error) {
      try {
        await user.delete();
      } catch (_) {}
      throw CloudException('firestore-failed', friendlyFirestoreError(error));
    }

    // 가입 전 미리보기에서는 색인의 이름만 읽었으므로, 가입이 끝난 뒤
    // 업체 문서를 다시 읽어 대표자 이름까지 담은 세션을 돌려줍니다.
    final CloudCompany? joinedCompany = await _loadCompanyQuietly(company.id);

    return CloudSession(
      account: CloudAccount(
        uid: user.uid,
        email: email.trim(),
        name: name,
        role: 'employee',
        companyId: company.id,
        jobTitle: jobTitle,
      ),
      company: joinedCompany ?? company,
    );
  }

  /// 업체 코드로 업체 조회 — 직원 가입 화면의 실시간 확인과 가입 제출에 씁니다.
  /// 코드는 대소문자 · 공백 · 하이픈 표기를 구분하지 않습니다.
  ///
  /// 가입 전(로그인 전)에도 업체 이름을 보여 줘야 하므로, 업체 문서(companies)를
  /// 직접 뒤지지 않고 공개 색인 `company_codes/{code}` 를 읽습니다.
  /// 색인에는 업체 id 와 이름만 있어 대표자 이름 · 사업자등록번호는 드러나지 않습니다.
  Future<CloudCompany?> findCompanyByCode(String code) async {
    final List<String> candidates = companyCodeCandidates(code);
    if (candidates.isEmpty) return null;
    for (final String candidate in candidates) {
      final DocumentSnapshot<Map<String, dynamic>> indexDoc =
          await _db.collection('company_codes').doc(candidate).get();
      if (!indexDoc.exists) continue;
      final Map<String, dynamic> data = indexDoc.data() ?? <String, dynamic>{};
      final String companyId = (data['companyId'] as String?) ?? '';
      if (companyId.isEmpty) continue;
      final String name = (data['name'] as String?) ?? '업체';
      // 로그인한 같은 업체 직원이면 대표자 이름까지 담은 업체 문서를 읽고,
      // 가입 전이면 색인의 이름만으로 답합니다.
      final CloudCompany? full = await _loadCompanyQuietly(companyId);
      if (full != null) return full;
      return CloudCompany(
        id: companyId,
        name: name,
        code: candidate,
        ownerName: '',
        createdAt: cloudDateTime(data['createdAt']) ?? DateTime.now(),
      );
    }
    return null;
  }

  /// 업체 문서를 읽되, 권한이 없거나 없으면 null (가입 전 미리보기용)
  Future<CloudCompany?> _loadCompanyQuietly(String companyId) async {
    try {
      return await _loadCompany(companyId);
    } catch (_) {
      return null;
    }
  }

  /// 입력한 코드를 Firestore 에 저장된 표기 후보로 바꿉니다. (예: site1234 → SITE-1234)
  static List<String> companyCodeCandidates(String raw) {
    final String compact = raw.replaceAll(RegExp(r'[\s-]'), '').toUpperCase();
    if (!RegExp(r'^SITE\d{4}$').hasMatch(compact)) {
      final String plain = raw.replaceAll(RegExp(r'\s'), '').toUpperCase();
      return plain.isEmpty ? const <String>[] : <String>[plain];
    }
    return <String>['SITE-${compact.substring(4)}'];
  }

  /// 중복 없는 SITE-XXXX 코드 발급
  ///
  /// companies 는 로그인한 업체 관계자만 읽을 수 있으므로(실사용 보안 규칙),
  /// 코드 중복 확인은 공개 색인 company_codes/{code} 문서의 존재 여부로 합니다.
  Future<String> _uniqueCompanyCode() async {
    final Random random = Random();
    for (int attempt = 0; attempt < 40; attempt++) {
      final String code = 'SITE-${1000 + random.nextInt(9000)}';
      final DocumentSnapshot<Map<String, dynamic>> taken =
          await _db.collection('company_codes').doc(code).get();
      if (!taken.exists) return code;
    }
    throw const CloudException(
      'code-exhausted',
      '업체 코드를 발급하지 못했습니다. 잠시 후 다시 시도해 주세요.',
    );
  }

  // ── 실시간 구독 ───────────────────────────────────────────────────────────

  /// 업체 하나의 자료(직원 · 현장 · 출근 · 일지)를 실시간으로 구독합니다.
  /// 돌려주는 구독들을 로그아웃할 때 취소하면 됩니다.
  List<StreamSubscription<dynamic>> listenCompany({
    required String companyId,
    required void Function(List<Map<String, dynamic>> rows) onUsers,
    required void Function(List<Map<String, dynamic>> rows) onProjects,
    required void Function(List<Map<String, dynamic>> rows) onAttendance,
    required void Function(List<Map<String, dynamic>> rows) onDailyLogs,
    void Function(Map<String, dynamic> data)? onSelfAccount,
    void Function(Object error)? onError,
  }) {
    final DocumentReference<Map<String, dynamic>> companyRef =
        _db.collection('companies').doc(companyId);
    final List<StreamSubscription<dynamic>> subscriptions =
        <StreamSubscription<dynamic>>[];

    void subscribe(
      Query<Map<String, dynamic>> query,
      void Function(List<Map<String, dynamic>> rows) onRows,
    ) {
      subscriptions.add(
        query.snapshots().listen(
          (QuerySnapshot<Map<String, dynamic>> snapshot) {
            onRows(<Map<String, dynamic>>[
              for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
                  in snapshot.docs)
                <String, dynamic>{...doc.data(), 'id': doc.id},
            ]);
          },
          onError: onError,
        ),
      );
    }

    subscribe(
      _db.collection('users').where('companyId', isEqualTo: companyId),
      onUsers,
    );
    // 지금 로그인한 사람의 users/{uid} 한 건을 따로 구독합니다.
    // 사업자가 '권한 설정'에서 관리자 권한을 켜 주면, 직원 앱이 새로고침 · 재로그인
    // 없이 바로 그 변화를 받아 상단의 [직원 모드 / 관리자 모드] 전환 탭을 엽니다.
    final String? selfUid = _auth.currentUser?.uid;
    if (selfUid != null && onSelfAccount != null) {
      subscriptions.add(
        _db.collection('users').doc(selfUid).snapshots().listen(
          (DocumentSnapshot<Map<String, dynamic>> snapshot) {
            final Map<String, dynamic>? data = snapshot.data();
            if (data != null) onSelfAccount(data);
          },
          onError: onError,
        ),
      );
    }
    subscribe(companyRef.collection('projects'), onProjects);
    subscribe(companyRef.collection('attendance'), onAttendance);
    subscribe(companyRef.collection('daily_logs'), onDailyLogs);
    return subscriptions;
  }

  /// 직원의 관리자 권한을 켜고 끕니다 — users/{uid}.hasAdminAccess 만 바꿉니다.
  ///
  /// role 은 'employee' 그대로 두므로 그 직원은 회사 직원 목록(출근 체크 ·
  /// 프로젝트 인원 배정)에 계속 남고, 관리자 화면도 함께 쓸 수 있게 됩니다.
  Future<void> setAdminAccess({
    required String uid,
    required bool hasAdminAccess,
  }) {
    if (uid.isEmpty) {
      throw const CloudException('missing-uid', '권한을 바꿀 직원 계정을 찾지 못했습니다.');
    }
    return _db.collection('users').doc(uid).set(
      <String, dynamic>{'hasAdminAccess': hasAdminAccess},
      SetOptions(merge: true),
    );
  }

  // ── 쓰기 ───────────────────────────────────────────────────────────────────

  Future<void> saveProject({
    required String companyId,
    required String projectId,
    required Map<String, dynamic> data,
  }) {
    return _db
        .collection('companies')
        .doc(companyId)
        .collection('projects')
        .doc(projectId)
        .set(data, SetOptions(merge: true));
  }

  Future<void> saveAttendance({
    required String companyId,
    required String recordId,
    required String employeeName,
    required DateTime checkIn,
  }) {
    return _db
        .collection('companies')
        .doc(companyId)
        .collection('attendance')
        .doc(recordId)
        .set(<String, dynamic>{
      'employeeName': employeeName,
      'checkIn': Timestamp.fromDate(checkIn),
    });
  }

  Future<void> deleteAttendance({
    required String companyId,
    required String recordId,
  }) {
    return _db
        .collection('companies')
        .doc(companyId)
        .collection('attendance')
        .doc(recordId)
        .delete();
  }

  Future<void> saveDailyLog({
    required String companyId,
    required String logId,
    required Map<String, dynamic> data,
  }) {
    return _db
        .collection('companies')
        .doc(companyId)
        .collection('daily_logs')
        .doc(logId)
        .set(data, SetOptions(merge: true));
  }

  /// 현장 일지 사진을 `daily_logs/{logId}/photos` 서브컬렉션에 사진 1장당
  /// 문서 1개로 저장하고, 그러고 나서 일지 문서(메타데이터)를 씁니다.
  ///
  /// · 사진 문서: `{ base64, label, order, createdAt }` (JPEG · 약 250KB 이하)
  /// · 일지 문서: [data] — photoCount · photoLabels 같은 메타데이터만
  /// · 사진 저장에 실패하면 이미 쓴 사진 문서를 되돌리고 한국어 안내를 답니다.
  /// · [onProgress] 는 (올린 장 수, 지금 장의 진행률 0~1) 을 받습니다.
  Future<void> saveDailyLogWithPhotos({
    required String companyId,
    required String logId,
    required Map<String, dynamic> data,
    required List<CloudPhotoUpload> photos,
    void Function(int uploadedCount, double currentFileFraction)? onProgress,
  }) async {
    final CollectionReference<Map<String, dynamic>> photosRef = _db
        .collection('companies')
        .doc(companyId)
        .collection('daily_logs')
        .doc(logId)
        .collection('photos');

    final List<String> writtenPhotoIds = <String>[];
    try {
      for (int i = 0; i < photos.length; i++) {
        final CloudPhotoUpload photo = photos[i];
        final Map<String, dynamic> fields = photo.toMap();
        final int base64Length = (fields['base64'] as String).length;
        if (base64Length > 900 * 1024) {
          // 정상 경로에서는 나오지 않습니다(압축 후 약 340KB). 방어용 확인.
          throw const CloudException(
            'photo-too-large',
            '사진 한 장이 저장 가능한 크기를 넘었습니다. 다른 사진을 골라 주세요.',
          );
        }
        await photosRef.doc(photo.id).set(fields);
        writtenPhotoIds.add(photo.id);
        onProgress?.call(i + 1, 0);
      }
      onProgress?.call(photos.length, 1);
      await _db
          .collection('companies')
          .doc(companyId)
          .collection('daily_logs')
          .doc(logId)
          .set(data, SetOptions(merge: true));
    } catch (error) {
      // 일지 문서를 남기지 못했으면 올리던 사진 문서도 되돌립니다.
      for (final String photoId in writtenPhotoIds) {
        try {
          await photosRef.doc(photoId).delete();
        } catch (_) {
          // 정리 실패는 무시 — 원래 오류를 알립니다.
        }
      }
      throw _photoCloudException(error);
    }
  }

  /// 일지 하나의 사진들을 `photos` 서브컬렉션에서 `order` 순서로 읽어 옵니다.
  /// (base64 는 그대로 담아 두고, 화면 쪽에서 바이트로 복원합니다)
  Future<List<CloudLogPhoto>> loadLogPhotos({
    required String companyId,
    required String logId,
  }) async {
    try {
      final QuerySnapshot<Map<String, dynamic>> snapshot = await _db
          .collection('companies')
          .doc(companyId)
          .collection('daily_logs')
          .doc(logId)
          .collection('photos')
          .orderBy('order')
          .get();
      final List<CloudLogPhoto> photos = <CloudLogPhoto>[];
      for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
          in snapshot.docs) {
        final CloudLogPhoto? photo = CloudLogPhoto.fromMap(doc.id, doc.data());
        if (photo != null) photos.add(photo);
      }
      return photos;
    } catch (error) {
      throw _photoCloudException(error);
    }
  }

  /// 일지 하나의 사진 문서를 모두 지웁니다. (일지 삭제 · 다시 저장할 때)
  Future<void> deleteLogPhotos({
    required String companyId,
    required String logId,
  }) async {
    final QuerySnapshot<Map<String, dynamic>> snapshot = await _db
        .collection('companies')
        .doc(companyId)
        .collection('daily_logs')
        .doc(logId)
        .collection('photos')
        .get();
    for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
        in snapshot.docs) {
      await doc.reference.delete();
    }
  }

  /// 일지에서 뺀 사진 몇 장의 문서만 지웁니다. (일지 수정)
  Future<void> deleteLogPhotosByIds({
    required String companyId,
    required String logId,
    required List<String> photoIds,
  }) async {
    final CollectionReference<Map<String, dynamic>> photosRef = _db
        .collection('companies')
        .doc(companyId)
        .collection('daily_logs')
        .doc(logId)
        .collection('photos');
    for (final String photoId in photoIds) {
      await photosRef.doc(photoId).delete();
    }
  }

  /// 현장 일지 한 건을 지웁니다 — 사진(`photos`) 문서를 먼저 지우고 일지 문서를 지웁니다.
  /// (일지 문서만 지우면 서브컬렉션 사진이 남아 용량을 차지합니다)
  Future<void> deleteDailyLog({
    required String companyId,
    required String logId,
  }) async {
    await deleteLogPhotos(companyId: companyId, logId: logId);
    await _db
        .collection('companies')
        .doc(companyId)
        .collection('daily_logs')
        .doc(logId)
        .delete();
  }

  CloudException _photoCloudException(Object error) {
    if (error is CloudException) return error;
    return CloudException('photo-save-failed', friendlyPhotoError(error));
  }

  // ── 변환 ───────────────────────────────────────────────────────────────────

  static CloudAccount _accountFromMap(String uid, Map<String, dynamic> data) {
    return CloudAccount(
      uid: uid,
      email: (data['email'] as String?) ?? '',
      name: (data['name'] as String?) ?? '이름 없음',
      role: (data['role'] as String?) ?? 'employee',
      companyId: (data['companyId'] as String?) ?? '',
      jobTitle: (data['jobTitle'] as String?) ?? '',
      hasAdminAccess: data['hasAdminAccess'] == true,
    );
  }

  static CloudCompany _companyFromMap(String id, Map<String, dynamic> data) {
    return CloudCompany(
      id: id,
      name: (data['name'] as String?) ?? '업체',
      code: (data['code'] as String?) ?? '',
      ownerName: (data['ownerName'] as String?) ?? '',
      createdAt: _toDateTime(data['createdAt']) ?? DateTime.now(),
      businessNumber: (data['businessNumber'] as String?) ?? '',
    );
  }

  /// Firestore Timestamp / DateTime / ISO 문자열 → DateTime
  static DateTime? _toDateTime(Object? value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
    return null;
  }
}

// -----------------------------------------------------------------------------
// 오류 문구 (한국어)
// -----------------------------------------------------------------------------

/// Firestore 문서 필드의 시간 값(Timestamp / DateTime / ISO 문자열 / 밀리초)을
/// DateTime 으로 바꿉니다. 값이 없거나 읽을 수 없으면 null.
DateTime? cloudDateTime(Object? value) {
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  if (value is String) return DateTime.tryParse(value);
  if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
  return null;
}

/// Firebase Auth 사용자 → [GoogleAuthUser]
GoogleAuthUser? googleAuthUserFrom(User? user) {
  if (user == null) return null;
  return GoogleAuthUser(
    uid: user.uid,
    email: (user.email ?? '').trim(),
    displayName: (user.displayName ?? '').trim(),
    photoUrl: user.photoURL,
  );
}

/// 사용자가 Google 로그인 창을 닫은 경우 (오류로 보지 않음)
bool isGooglePopupCancelled(String code) {
  return code == 'popup-closed-by-user' ||
      code == 'cancelled-popup-request' ||
      code == 'web-context-cancelled';
}

/// 브라우저가 Google 로그인 팝업을 막은 경우 — 리디렉션 방식으로 넘어갑니다.
bool isGooglePopupBlocked(String code) {
  return code == 'popup-blocked' ||
      code == 'operation-not-supported-in-this-environment';
}

/// FirebaseAuthException.code → 화면에 보여 줄 한국어 안내
String friendlyAuthError(String code) {
  switch (code) {
    case 'invalid-email':
      return '이메일 형식이 올바르지 않습니다. 예: you@example.com';
    case 'missing-email':
      return '이메일을 입력해 주세요.';
    case 'email-already-in-use':
      return '이미 가입된 이메일입니다. 로그인하거나 다른 이메일로 가입해 주세요.';
    case 'weak-password':
      return '비밀번호는 6자 이상이어야 합니다.';
    case 'user-not-found':
    case 'wrong-password':
    case 'invalid-credential':
    case 'invalid-login-credentials':
      return '이메일 또는 비밀번호가 올바르지 않습니다.';
    case 'user-disabled':
      return '사용이 중지된 계정입니다. 관리자에게 문의해 주세요.';
    case 'too-many-requests':
      return '시도가 너무 많습니다. 잠시 후 다시 시도해 주세요.';
    case 'network-request-failed':
      return '네트워크 연결을 확인한 뒤 다시 시도해 주세요.';
    case 'operation-not-allowed':
      return '이 로그인 방식이 사용 설정되어 있지 않습니다. Firebase 콘솔의 Authentication → Sign-in method 에서 켜 주세요.';
    case 'unauthorized-domain':
      return '이 사이트 주소가 Firebase 승인 도메인에 없습니다. Firebase 콘솔의 승인된 도메인에 추가해 주세요.';
    case 'popup-blocked':
      return '브라우저가 Google 로그인 팝업을 막았습니다. 팝업을 허용한 뒤 다시 시도해 주세요.';
    case 'popup-closed-by-user':
    case 'cancelled-popup-request':
    case 'web-context-cancelled':
      return 'Google 로그인 창이 닫혔습니다. 다시 시도해 주세요.';
    case 'account-exists-with-different-credential':
      return '같은 이메일로 다른 방식(이메일 · 비밀번호)으로 가입한 계정이 있습니다. 이메일로 로그인해 주세요.';
    case 'google-sign-in-failed':
      return 'Google 로그인을 시작하지 못했습니다. 잠시 후 다시 시도해 주세요.';
    case 'credential-already-in-use':
      return '이미 다른 계정에 연결된 Google 계정입니다. 이메일로 로그인해 주세요.';
    case 'requires-recent-login':
      return '보안을 위해 다시 로그인한 뒤 시도해 주세요.';
    case 'internal-error':
      return 'Firebase 내부 오류가 발생했습니다. 잠시 후 다시 시도해 주세요.';
    default:
      return '로그인 처리 중 문제가 생겼습니다. ($code)';
  }
}

/// 사진 저장(Firestore) 오류 → 한국어 안내
///
/// Storage 를 쓰지 않고 사진을 Firestore 문서(base64)로 저장하므로, 문서 크기
/// 한도(1MB) · 권한 · 네트워크처럼 실제로 생길 수 있는 오류를 안내합니다.
String friendlyPhotoError(Object error) {
  if (error is CloudException) return error.message;
  if (error is FirebaseException) {
    final String detail = error.message ?? '';
    final String lower = detail.toLowerCase();
    switch (error.code) {
      case 'permission-denied':
        return '사진을 저장할 권한이 없습니다. Firestore 보안 규칙을 확인해 주세요. (permission-denied)';
      case 'unavailable':
        return '서버에 연결하지 못해 사진을 저장하지 못했습니다. 네트워크를 확인한 뒤 다시 시도해 주세요.';
      case 'resource-exhausted':
        return 'Firestore 무료 사용량을 초과했습니다. 잠시 후 다시 시도해 주세요. (resource-exhausted)';
      case 'deadline-exceeded':
        return '사진 저장이 시간 안에 끝나지 않았습니다. 네트워크를 확인한 뒤 다시 시도해 주세요.';
      case 'invalid-argument':
      case 'out-of-range':
        if (lower.contains('maximum') ||
            lower.contains('size') ||
            lower.contains('document')) {
          return '사진이 Firestore 문서 크기 한도(1MB)를 넘었습니다. 사진을 조금 작게 줄여 다시 시도해 주세요.';
        }
        return '사진 저장 요청이 올바르지 않습니다. 사진을 다시 골라 주세요. (${error.code})';
      default:
        return '사진을 저장하지 못했습니다. 잠시 후 다시 시도해 주세요. (${error.code})';
    }
  }
  return '사진을 저장하지 못했습니다. 잠시 후 다시 시도해 주세요.';
}

/// Firestore 오류 → 한국어 안내
String friendlyFirestoreError(Object error) {
  if (error is CloudException) return error.message;
  if (error is FirebaseException) {
    switch (error.code) {
      case 'permission-denied':
        return '데이터 접근 권한이 없습니다. Firestore 보안 규칙을 확인해 주세요.';
      case 'unavailable':
        return '서버에 연결하지 못했습니다. 네트워크를 확인한 뒤 다시 시도해 주세요.';
      case 'not-found':
        return '요청한 자료를 찾을 수 없습니다.';
      case 'resource-exhausted':
        return '요청이 너무 많습니다. 잠시 후 다시 시도해 주세요.';
      default:
        return '데이터 처리 중 문제가 생겼습니다. (${error.code})';
    }
  }
  if (error is FirebaseAuthException) return friendlyAuthError(error.code);
  return '데이터 처리 중 문제가 생겼습니다.';
}
