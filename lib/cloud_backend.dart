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
//    companies/{companyId}                  업체 (name, code, ownerName, createdAt)
//    users/{uid}                            계정 (email, name, role, companyId, jobTitle)
//    companies/{companyId}/projects/{id}     현장
//    companies/{companyId}/attendance/{id}   출근 기록
//    companies/{companyId}/daily_logs/{id}   현장 일지
//
//  Firebase Storage 구조 (현장 일지 사진)
//    companies/{companyId}/daily_logs/{logId}/{index}_{timestamp}.jpg
//    → 업로드 후 받은 다운로드 URL 을 daily_logs 문서의 photoUrls(와
//      photos[].url) 에 저장합니다.
// =============================================================================

import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';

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
  });

  final String id;
  final String name;
  final String code;
  final String ownerName;
  final DateTime createdAt;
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
  });

  final String uid;
  final String email;

  /// 'owner' | 'employee'
  final String role;
  final String name;
  final String companyId;
  final String jobTitle;

  bool get isOwner => role == 'owner';
}

/// 로그인 · 가입 결과 — 계정과 그 계정이 속한 업체
class CloudSession {
  const CloudSession({required this.account, required this.company});

  final CloudAccount account;
  final CloudCompany company;
}

// -----------------------------------------------------------------------------
// 백엔드
// -----------------------------------------------------------------------------

class CloudBackend {
  CloudBackend({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
    FirebaseStorage? storage,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _db = firestore ?? FirebaseFirestore.instance,
        _storage = storage ?? FirebaseStorage.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;
  final FirebaseStorage _storage;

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

  // ── 회원가입 ───────────────────────────────────────────────────────────────

  /// 사업자 가입 — Auth 계정 → 업체 문서 + 고유 업체 코드 → users/{uid}(role: owner)
  Future<CloudSession> signUpOwner({
    required String companyName,
    required String ownerName,
    required String email,
    required String password,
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
        'createdAt': Timestamp.fromDate(now),
      });
      await _db.collection('users').doc(user.uid).set(<String, dynamic>{
        'uid': user.uid,
        'email': email.trim(),
        'name': ownerName,
        'role': 'owner',
        'companyId': companyRef.id,
        'jobTitle': '',
        'createdAt': Timestamp.fromDate(now),
      });
      return CloudSession(
        account: CloudAccount(
          uid: user.uid,
          email: email.trim(),
          name: ownerName,
          role: 'owner',
          companyId: companyRef.id,
        ),
        company: CloudCompany(
          id: companyRef.id,
          name: companyName,
          code: code,
          ownerName: ownerName,
          createdAt: now,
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
        'createdAt': Timestamp.fromDate(DateTime.now()),
      });
    } catch (error) {
      try {
        await user.delete();
      } catch (_) {}
      throw CloudException('firestore-failed', friendlyFirestoreError(error));
    }

    return CloudSession(
      account: CloudAccount(
        uid: user.uid,
        email: email.trim(),
        name: name,
        role: 'employee',
        companyId: company.id,
        jobTitle: jobTitle,
      ),
      company: company,
    );
  }

  /// 업체 코드로 업체 조회 — 직원 가입 화면의 실시간 확인과 가입 제출에 씁니다.
  /// 코드는 대소문자 · 공백 · 하이픈 표기를 구분하지 않습니다.
  Future<CloudCompany?> findCompanyByCode(String code) async {
    final List<String> candidates = companyCodeCandidates(code);
    if (candidates.isEmpty) return null;
    for (final String candidate in candidates) {
      final QuerySnapshot<Map<String, dynamic>> snapshot = await _db
          .collection('companies')
          .where('code', isEqualTo: candidate)
          .limit(1)
          .get();
      if (snapshot.docs.isNotEmpty) {
        final QueryDocumentSnapshot<Map<String, dynamic>> doc = snapshot.docs.first;
        return _companyFromMap(doc.id, doc.data());
      }
    }
    return null;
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
  Future<String> _uniqueCompanyCode() async {
    final Random random = Random();
    for (int attempt = 0; attempt < 40; attempt++) {
      final String code = 'SITE-${1000 + random.nextInt(9000)}';
      final QuerySnapshot<Map<String, dynamic>> snapshot = await _db
          .collection('companies')
          .where('code', isEqualTo: code)
          .limit(1)
          .get();
      if (snapshot.docs.isEmpty) return code;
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
    subscribe(companyRef.collection('projects'), onProjects);
    subscribe(companyRef.collection('attendance'), onAttendance);
    subscribe(companyRef.collection('daily_logs'), onDailyLogs);
    return subscriptions;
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

  /// 현장 일지 사진 여러 장을 Firebase Storage 에 올리고 다운로드 URL 을 돌려줍니다.
  ///
  /// 경로: `companies/{companyId}/daily_logs/{logId}/{index}_{timestamp}.jpg`
  /// [onProgress] 는 (올린 장 수, 지금 장의 진행률 0~1) 을 받습니다.
  /// Storage 가 사용 설정되지 않았거나 보안 규칙이 막으면 [CloudException] 을 던집니다.
  Future<List<String>> uploadLogPhotos({
    required String companyId,
    required String logId,
    required List<Uint8List> photos,
    void Function(int uploadedCount, double currentFileFraction)? onProgress,
  }) async {
    final List<String> downloadUrls = <String>[];
    for (int i = 0; i < photos.length; i++) {
      final String path = 'companies/$companyId/daily_logs/$logId/'
          '${i}_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final Reference ref = _storage.ref(path);
      try {
        final UploadTask task = ref.putData(
          photos[i],
          SettableMetadata(contentType: 'image/jpeg'),
        );
        task.snapshotEvents.listen(
          (TaskSnapshot snapshot) {
            final int total = snapshot.totalBytes;
            if (total <= 0) return;
            onProgress?.call(i, snapshot.bytesTransferred / total);
          },
          onError: (Object _) {
            // 최종 오류는 아래 await task 에서 잡습니다.
          },
        );
        await task;
        downloadUrls.add(await ref.getDownloadURL());
        onProgress?.call(i + 1, 0);
      } on FirebaseException catch (error) {
        throw CloudException(
          'storage-${error.code}',
          friendlyStorageError(error),
        );
      } catch (error) {
        throw CloudException('storage-failed', friendlyStorageError(error));
      }
    }
    onProgress?.call(photos.length, 1);
    return downloadUrls;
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
    );
  }

  static CloudCompany _companyFromMap(String id, Map<String, dynamic> data) {
    return CloudCompany(
      id: id,
      name: (data['name'] as String?) ?? '업체',
      code: (data['code'] as String?) ?? '',
      ownerName: (data['ownerName'] as String?) ?? '',
      createdAt: _toDateTime(data['createdAt']) ?? DateTime.now(),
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
      return '이메일 로그인이 사용 설정되어 있지 않습니다. Firebase 콘솔에서 이메일/비밀번호 로그인을 켜 주세요.';
    case 'unauthorized-domain':
      return '이 사이트 주소가 Firebase 승인 도메인에 없습니다. Firebase 콘솔의 승인된 도메인에 추가해 주세요.';
    case 'requires-recent-login':
      return '보안을 위해 다시 로그인한 뒤 시도해 주세요.';
    case 'internal-error':
      return 'Firebase 내부 오류가 발생했습니다. 잠시 후 다시 시도해 주세요.';
    default:
      return '로그인 처리 중 문제가 생겼습니다. ($code)';
  }
}

/// Firebase Storage 오류 → 한국어 안내
///
/// 웹에서 버킷이 없거나 Storage 를 아직 사용 설정하지 않으면 오류 코드가
/// `unknown` 으로 오고 메시지에 404 가 들어오는 경우가 있어 그 경우도 안내합니다.
String friendlyStorageError(Object error) {
  if (error is CloudException) return error.message;
  if (error is FirebaseException) {
    final String detail = error.message ?? '';
    switch (error.code) {
      case 'unauthorized':
      case 'permission-denied':
        return '사진 저장 권한이 없습니다. Firebase Storage 보안 규칙에서 로그인한 사용자의 업로드를 허용해 주세요. (${error.code})';
      case 'bucket-not-found':
      case 'not-found':
      case 'object-not-found':
        return '사진 저장 공간(Storage 버킷)을 찾을 수 없습니다. Firebase 콘솔 > Storage 에서 사용 설정했는지 확인해 주세요. (${error.code})';
      case 'quota-exceeded':
        return '저장 공간 한도를 초과했습니다. Firebase 요금제 · 사용량을 확인해 주세요. (${error.code})';
      case 'canceled':
        return '사진 업로드가 취소되었습니다. (${error.code})';
      case 'retry-limit-exceeded':
        return '사진 업로드가 시간 안에 끝나지 않았습니다. 네트워크를 확인한 뒤 다시 시도해 주세요. (${error.code})';
      case 'unknown':
        if (detail.contains('404') ||
            detail.toLowerCase().contains('not found') ||
            detail.toLowerCase().contains('bucket')) {
          return 'Firebase Storage 가 아직 사용 설정되지 않았거나 버킷 주소가 다릅니다. Firebase 콘솔 > Storage 에서 시작하기를 눌러 주세요. (unknown/404)';
        }
        return '사진 업로드 중 알 수 없는 오류가 생겼습니다. Firebase 콘솔에서 Storage 사용 설정과 보안 규칙을 확인해 주세요. (unknown) $detail';
      default:
        return '사진 업로드 중 문제가 생겼습니다. (${error.code})';
    }
  }
  return '사진 업로드 중 문제가 생겼습니다. ($error)';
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
