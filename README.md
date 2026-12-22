# 오늘도 출근 — 현장 · 인력 관리 앱 (UI 프로토타입)

> ### 🌐 웹에서 바로 열어보기: <https://zzkissme.github.io/smart-site-app/>
>
> 설치 없이 브라우저에서 실제로 눌러볼 수 있습니다. 첫 화면에서 **데모 업체(TEST-0000)로 바로 둘러보기**
> (김민수 직원 / 김대표 관리자)를 누르거나, **사업자로 가입해 업체 코드를 발급**받고 그 코드로
> **직원 가입**까지 해 볼 수 있습니다. 출근 체크, 현장 일지 작성, 프로젝트 인원 배정도 그대로 테스트해 보세요.
> 실제 계정으로 가입한 자료는 **집 NAS 의 PocketBase(https://sachun.i234.me)에 저장되므로 새로고침해도 그대로 남습니다.**
> (데모 체험 `김민수 · 직원` / `김대표 · 관리자` 는 예전처럼 메모리 더미데이터로만 동작합니다)

Flutter 한 파일(`lib/main.dart`)로 만든 직원/관리자 모드 UI에 **PocketBase(이메일 · 비밀번호 로그인,
Google OAuth2, 실시간 SSE 동기화, 파일 사진 저장)** 를 붙였습니다. 서버 관련 코드는
`lib/cloud_backend.dart` 한 파일에만 있습니다.

## 백엔드: PocketBase (2026-12-13 전환)

Firebase(프로젝트 `smart-site-app-5aae6`)에서 집 NAS 의 PocketBase `https://sachun.i234.me`
(PocketBase v0.43.1 · Docker)로 옮겼습니다.

| 컬렉션 | 종류 | 용도 | 접근 규칙 요약 |
| --- | --- | --- | --- |
| `users` | auth | 계정(email · name · role · companyId · jobTitle · hasAdminAccess) | 같은 업체 구성원만 목록/조회, 본인 문서 수정, 사업자는 같은 업체 직원의 `hasAdminAccess` 수정 |
| `companies` | base | 업체(name · code · ownerName · ownerUid · businessNumber) | 사업자 본인 또는 같은 업체 구성원만, 목록 조회는 막음 |
| `company_codes` | base | 업체 코드 색인(공개 읽기 · 이름만) | 조회는 공개, 목록은 막음 |
| `projects` · `attendance` · `daily_logs` | base | 현장 · 출근 · 현장 일지 | 같은 `companyId` 소속 로그인 사용자만 |
| `daily_logs.photoFiles` | 파일 필드 | 현장 사진 실제 이미지 | 장당 20MB · 최대 20장 (image/jpeg · png · webp · gif) |

- 로그인: 이메일 · 비밀번호 + **Google OAuth2**(PocketBase `users` 컬렉션에 Google 공급자 등록,
  Google Cloud OAuth 클라이언트의 승인된 리디렉션 URI `https://sachun.i234.me/api/oauth2-redirect`).
  웹 앱은 로그인 화면에서 Google 로 넘어갔다가 `?code=...&state=...` 로 돌아오며, 돌아온 주소는
  바로 정리되어 초대 링크(`?code=SITE-0000`)와 섞이지 않습니다.
- 실시간: `/api/realtime`(SSE) 구독 → 바뀐 컬렉션을 다시 읽어 화면에 반영합니다.
- 사진: base64 문서 대신 실제 파일로 올리고, 일지 문서에는 설명(photos JSON)만 둡니다.
- 이전 결과(2026-12-13): companies 1 · company_codes 1 · users 2 · projects 1 · attendance 2 ·
  daily_logs 2 · 사진 0건을 **원래 문서 id 그대로** 옮겼습니다.
- 남은 일: 기존 이메일/비밀번호 계정 2개(사업자 1 · 직원 1)는 Firebase 비밀번호 해시를
  꺼낼 수 없어 PocketBase 에 비밀번호가 없습니다. 관리자 화면에서 새 비밀번호를 정하거나
  메일 재설정(SMTP 설정 필요)을 쓰면 됩니다. Google 계정은 그대로 로그인됩니다.

## 웹 데모 배포 방식

- 배포되는 파일은 `gh-pages` 브랜치에 있습니다: Flutter 3.50.1 / Dart 3.14 로
  `flutter build web --release --base-href "/smart-site-app/"` 빌드한 결과(`build/web`)를 그대로 올린 것입니다.
- 저장소의 **Settings → Pages → Build and deployment → Source: Deploy from a branch → `gh-pages` / `(root)`**
  로 지정하면 <https://zzkissme.github.io/smart-site-app/> 에서 열립니다.
- 자동 배포로 바꾸려면 `.github/workflows/deploy.yml` 워크플로우를 저장소에 커밋하고
  **Settings → Pages → Source** 를 `GitHub Actions` 로 바꾸면 `main` push 마다 다시 빌드됩니다.
  (지금은 연결된 GitHub 앱에 워크플로우 파일 쓰기 권한이 없어 Actions 대신 빌드 결과를 직접 올렸습니다.)
- 배포된 사이트는 공개(public) 주소이므로 더미데이터 외에 개인정보나 비밀값을 넣지 마세요.
- 내용을 바꿔 다시 배포하려면: `flutter build web --release --base-href "/smart-site-app/"` 로 빌드하고
  `build/web` 내용을 `gh-pages` 브랜치 루트에 올리면 1~2분 안에 사이트에 반영됩니다.
- 단, `main.dart.js` 는 같은 이름이라 GitHub Pages 캐시(`max-age=600`)와 브라우저 캐시에
  이전 빌드가 남을 수 있습니다(최대 10분). 바로 확인해야 할 때는 `main.dart.js` 를 `main.<커밋>.dart.js`
  처럼 버전이 붙은 이름으로 함께 올리고 `flutter_bootstrap.js` 안의 `main.dart.js` 참조를 그 이름으로 바꿉니다.
  (2026-12-02 대시보드 배포 때 이렇게 올렸고, 같은 날 일지 수정 배포도 `main.17814d7.dart.js` 로 올렸습니다.
  다음 빌드에서는 다시 `main.dart.js` 로 재생성됩니다.)
- **`index.html` 의 bootstrap 참조에도 빌드 버전을 붙입니다** (2026-12-02 광고 배너 배포부터).
  `flutter_bootstrap.js` 자체도 10분 캐시에 걸려 예전 엔트리포인트를 계속 가리키기 때문입니다.
  올리기 전에 `index.html` 의 `<script src="flutter_bootstrap.js">` 를
  `flutter_bootstrap.js?v=<커밋>` 로 바꾸면, 새 주소로 받으므로 바로 새 빌드가 열립니다.
  (지금 배포본은 `?v=84d0db8` — PocketBase 전환 빌드, 엔트리포인트 `main.dart.js`)
    예) `sed -i -E 's|src="flutter_bootstrap\.js(\?v=[0-9a-f]+)?"|src="flutter_bootstrap.js?v=84d0db8"|' index.html`

## 운영자 관리자 페이지 (2026-12-23)

- 주소: <https://zzkissme.github.io/smart-site-app/admin/> (`web/admin/index.html` → 빌드 시
  `build/web/admin/index.html` 로 그대로 복사됩니다. Flutter 앱 화면에는 링크를 넣지 않았습니다.)
- PocketBase **슈퍼유저** 계정으로 로그인합니다 (`POST /api/collections/_superusers/auth-with-password`).
  비밀번호는 페이지·저장소 어디에도 넣지 않으며, 토큰은 `sessionStorage`(기본: 이 브라우저에 로그인 유지 체크 시 `localStorage`)에만 둡니다. `401` 을 받으면 토큰을 지우고 로그인 화면으로 돌아갑니다.
- 탭: **요약**(KPI 7종 + 업체별 사용 용량 막대 랭킹) · **업체 목록**(검색·정렬, 행을 누르면 소속 사용자·프로젝트·최근 일지·사진 상세) · **사용자**(업체 필터·검색·관리자 권한) · **현장 일지·사진**(업체 필터, 용량 큰 순·최신 순, 사진 미리보기, 일지 삭제) · **업체 코드**.
- 업체별 사용 용량 = **사진 파일 실제 크기**(`daily_logs.photoFiles`, 파일마다 `HEAD /api/files/daily_logs/{id}/{file}` 의 `Content-Length`; 응답에 크기가 없으면 `Range: bytes=0-0` → 일반 `GET` 순서로 보완, 동시 6개) + **DB 레코드 크기**(그 업체에 속한 `companies`·`company_codes`·`users`·`projects`·`attendance`·`daily_logs` 레코드의 UTF-8 JSON 바이트 합).
- PocketBase 가 `Access-Control-Allow-Origin: *` 와 OPTIONS preflight(`authorization` 헤더 허용)를 응답하므로 브라우저에서 파일 크기 조회가 가능합니다. 사진 미리보기는 `POST /api/files/token` 으로 받은 파일 토큰을 `?token=` 으로 붙여 `<img>` 에 표시합니다.

## 로컬 실행 방법

이 저장소에는 `lib/main.dart`, `pubspec.yaml`, `web/` 이 들어 있습니다. 내 PC에서 직접 실행하려면:

```bash
flutter pub get
flutter run -d chrome      # 웹으로 실행
```

iOS / Android 로도 돌려 보려면 한 번만 플랫폼 폴더를 만들면 됩니다(`flutter create` 가
`lib/main.dart`·`pubspec.yaml` 을 덮어쓸 수 있으니 먼저 백업).

```bash
cp lib/main.dart /tmp/main.dart.keep && cp pubspec.yaml /tmp/pubspec.yaml.keep
flutter create --platforms=ios,android --project-name smart_site_app .
cp /tmp/main.dart.keep lib/main.dart && cp /tmp/pubspec.yaml.keep pubspec.yaml
```

- 추가 패키지 목록은 `pubspec.yaml` 에 있습니다(`firebase_*`, `image_picker`, `image`). `flutter pub get` 한 번이면 됩니다.
- 저장은 `Ctrl+S`(VS Code) 또는 `r` 키(터미널)로 핫 리로드하면 됩니다.

## 로그인 · 가입 (업체 코드)

첫 화면은 **로그인 / 회원가입**입니다. 모든 데이터는 업체(Company) 단위로 나뉘고,
지금 로그인한 업체의 직원 · 프로젝트 · 출근기록 · 현장 일지만 보입니다.

| 구분 | 입력 | 결과 |
| --- | --- | --- |
| **로그인** | 이메일 · 비밀번호(6자 이상) | 가입한 계정으로 로그인. 새로고침해도 로그인 유지 |
| **사업자(관리자) 가입** | 회사명 · 대표자 이름 · **사업자등록번호(10자리)** · 이메일 · 비밀번호 | Firebase Auth 계정 → 고유 업체 코드(`SITE-XXXX`) 발급 → 코드 발급 카드(초대 링크 복사) → `관리자 화면 시작하기` |
| **직원 가입** | 업체 코드(입력하면 업체명 실시간 확인) · 이름 · 직책(선택) · 이메일 · 비밀번호 | 그 업체 소속 직원으로 등록(`users/{uid}`, `role: employee`) → 직원 화면 진입. 관리자 모드 `직원 출근` 과 프로젝트 인원 배정에 바로 반영 |
| **데모 체험** | 버튼 한 번 | 업체 코드 `TEST-0000` 테스트기업 — 김민수(직원) 또는 김대표(관리자) · Firebase 에 아무것도 쓰지 않는 메모리 데모 |

- 관리자 대시보드 맨 위에 **우리 업체명 + 업체 코드(복사 버튼)** 카드가 있고, 우측 상단
  프로필 아바타를 누르면 내 정보 · 업체 코드 · **`로그아웃 / 다른 계정으로 전환`** 이 나옵니다.
  (사업자로 가입해 코드를 만든 뒤 로그아웃 → 직원으로 그 코드를 넣어 가입하는 테스트가 바로 됩니다)
  복사 버튼은 코드가 아니라 **초대 링크**를 복사합니다. (아래 `## 초대 링크 (2026-12-02)`)
- 기존의 `직원 모드 / 관리자 모드` 전환 탭은 **데모 사업자 계정(`김대표 · 관리자`)에서만** 보입니다.
  실제 가입 계정은 물론 **데모 직원 계정(`김민수 · 직원`)에서도** 전환 탭이 나오지 않고 직원 화면만 열리며,
  전환 자리에 `사업자 계정 · 관리자 화면` / `직원 계정 · 직원 화면` 안내 바가 나옵니다.
  (권한은 계정 역할로만 갈립니다 — `allowModeSwitch` 는 `isDemo && role.isOwner` 일 때만 true)
- 로그인 세션은 Firebase Auth 에 남습니다. 새로고침(F5)해도 로그인 · 업체 코드 · 데이터가 유지되고,
  `FirebaseAuth.instance.currentUser` 가 있으면 `users/{uid}` 와 그 업체 자료를 다시 읽어 시작합니다.
- 로그아웃하면 Firestore 실시간 구독을 끊고 `FirebaseAuth.instance.signOut()` 합니다.

## Google 로그인 (2026-12-02)

이메일 · 비밀번호 없이 **Google 계정으로 로그인 · 가입**할 수 있습니다.

- **Firebase 콘솔 설정** (이미 완료됨, 프로젝트 `smart-site-app-5aae6`)
  - Authentication → Sign-in method → **Google** 사용 설정
  - Authentication → Settings → 승인된 도메인에 **`zzkissme.github.io`** 추가
- **버튼**: 로그인 / 회원가입 카드 맨 위 `Google로 계속하기` (흰 배경 · 테두리 · 컬러 G 마크).
  누르면 `GoogleAuthProvider` + `signInWithPopup` 으로 Google OAuth 창이 뜨고,
  팝업이 차단된 브라우저에서는 `signInWithRedirect` 로 자동 전환하며, 돌아온 결과는
  앱을 새로 열 때 `getRedirectResult()` 로 받습니다. 사용자가 창을 닫으면 조용히 버튼만 돌아옵니다.
- **처음 로그인한 Google 계정** → 바로 들어가지 않고 **`Google 가입 마무리`** 화면으로 이동
  - 이름: Google 프로필 이름을 미리 채우고 수정 가능
  - 역할 선택: **사업자(관리자)** 또는 **직원**
    - 사업자: 회사명 + **사업자등록번호(10자리)** 입력 → 가입 완료 시 `companies` 문서와 고유 업체 코드(`SITE-XXXX`)가 **한 번에(batch)** 만들어지고 `users/{uid}`(`role: owner`, `hasAdminAccess: true`) 저장
    - 직원: 업체 코드 입력 → 입력하는 동안 업체명 **실시간 확인** + 직책 입력 → `users/{uid}`(`role: employee`)
  - `가입 완료` 를 누르면 **곧바로 메인 화면**(사업자 = 관리자 화면 / 직원 = 직원 화면)으로 들어갑니다.
  - `취소` 를 누르면 Firebase 로그인을 정리하고 로그인 화면으로 돌아옵니다.
- **이미 가입한 Google 계정**(`users/{uid}` 문서 있음) → 가입 마무리 없이 **그 업체의 화면으로 바로 진입**
- 같은 이메일로 이메일 · 비밀번호 가입이 이미 있으면 Google 로그인 대신 이메일 로그인을 안내합니다
  (`account-exists-with-different-credential`).
- 저장 필드에 `signInProvider: 'google'`(선택: `photoUrl`)을 함께 남겨, 나중에 로그인 수단을 구분할 수 있습니다.
- 테스트: `test/google_auth_test.dart` — 버튼 노출, 처음 Google 계정의 가입 마무리 분기(사업자 · 직원),
  이미 가입한 Google 계정의 바로 진입, 취소 · 팝업 차단 오류 문구를 Firebase 없이(가짜 `GoogleAuthClient`) 확인합니다.
- iOS / Android 앱으로 확장할 때: 지금 코드는 **웹(팝업 · 리디렉션)** 경로입니다. 네이티브 앱에서는
  `google_sign_in` 패키지로 ID 토큰을 받아 `GoogleAuthProvider.credential(idToken: ...)` +
  `signInWithCredential()` 로 로그인하고, Firebase 콘솔에 Android(SHA-1) · iOS 앱을 등록해야 합니다.

## 초대 링크 — 업체 코드 자동 입력 (2026-12-02)

사업자가 직원에게 업체 코드를 불러 줄 때, 코드를 불러 주는 대신 **링크 한 줄**을 보낼 수 있습니다.

- **복사하는 곳 3곳** — 모두 같은 주소를 복사합니다.
  1. 관리자 대시보드 맨 위 `우리 업체` 카드의 링크 버튼 (툴툴팁 `초대 링크 복사`)
  2. 우상단 프로필 시트의 같은 카드
  3. 사업자 가입 직후 업체 코드 발급 화면의 `초대 링크 복사` 버튼
  - 코드 문자열(`SITE-1234`)만 필요한 때는 카드 오른쪽 아래 **`코드만 복사`** 를 누릅니다.
- **링크 모양** — 지금 열린 주소를 그대로 씁니다. (배포본이면 `https://zzkissme.github.io/smart-site-app/?code=SITE-1234`)
  기존 쿼리(`?v=...` 캐시 버전)와 해시는 지우고 `?code=` 만 남깁니다. (`lib/invite_link.dart`)
- **링크를 열면** — 로그인하지 않은 상태면 **회원가입 → 직원 가입** 탭이 열리고 업체 코드 칸에 코드가
  **미리 채워집니다.** (입력한 것처럼 업체명도 바로 확인됩니다. `업체 확인 · 테스트기업`)
  이미 로그인되어 있으면 기존 세션을 그대로 씁니다. (링크가 로그인을 바꾸지 않습니다)
- **Google로 계속하기** 로 처음 가입해도 `Google 가입 마무리` 화면이 **직원 + 업체 코드**로 열립니다.
- 주소의 `?code=` 는 해시 라우팅(`#/signup?code=...`)도 방어적으로 읽고, 영문·숫자·하이픈 3~24자가
  아니면 무시합니다. 코드는 대문자로 다듬어 채웁니다.
- 테스트: `test/invite_link_test.dart` — 링크 만들기, 주소에서 코드 읽기(쿼리 · 해시 · 가짜 값),
  링크로 연 직원 가입 화면 자동 채움, Google 가입 마무리로 이어지는지.

## 사업자등록번호 확인 (2026-12-02)

사업자(관리자) 가입 화면과 `Google 가입 마무리`(사업자) 화면에 **사업자등록번호 입력칸**이 생겼습니다.

- 입력칸은 숫자만 받고 **`000-00-00000` 으로 자동 포맷**합니다. 10자리를 다 넣으면 바로 통과/오류를 보여 줍니다.
- **검증 1 — 국세청 체크섬** (항상): 가중치 `[1, 3, 7, 1, 3, 7, 1, 3, 5]` + 9번째 자리 보정 규칙.
  한 자리만 틀리거나 아무 숫자나 넣은 번호는 가입되지 않습니다. (예: `124-81-00998` 통과 · `123-45-67890` 거부)
- **검증 2 — 국세청 상태조회** (키가 있을 때): 공공데이터포털 `api.odcloud.kr/api/nts-businessman/v1/status`
  로 계속사업자 · 휴업 · 폐업 · 미등록을 확인하고, **폐업 · 미등록은 가입을 막습니다.** (`lib/business_lookup.dart`)
  - 지금은 **키가 비어 있어 체크섬까지만** 동작합니다. 켜려면
    ① [data.go.kr](https://www.data.go.kr) 에서 '국세청_사업자등록정보 진위확인 및 상태조회 서비스' 활용신청(무료)
    → ② 마이페이지 인증키(Decoding) 복사 → ③ `flutter build web --release --dart-define=NTS_SERVICE_KEY=발급받은키`
    (또는 `lib/business_lookup.dart` 의 `kBusinessStatusServiceKey` 기본값에 직접 넣기)
  - 키가 있어도 **통신 오류 · 할당량 초과면 가입을 막지 않습니다.** (국세청 장애로 신규 가입이 전부 막히는 일 방지)
- 번호는 `companies/{companyId}.businessNumber` 에 **숫자 10자리**로 저장되고, 가입 완료 화면에서도 확인됩니다.
- 테스트: `test/business_number_test.dart` — 체크섬(정상 · 오타 · 자릿수), 자동 포맷, 상태조회(계속/폐업/미등록/통신오류),
  가입 화면에서 틀린 번호는 가입되지 않고 맞는 번호라야 발급 화면으로 넘어가는지.

## 화면 구성

모든 화면의 **하단 NavigationBar 바로 아래, 화면 맨 밑에 광고 배너 자리**(높이 52dp + 여백)가 고정되어 있습니다.
자세한 설정 방법은 아래 `## 하단 광고 배너 자리` 를 보세요.

| 모드 | 탭 | 내용 |
| --- | --- | --- |
| 직원 | 출근 체크 | 오늘 날짜·직원명·출근 상태 배지, 출근 시각, `출근하기` 버튼(현장 선택 없음), 월간 출근 달력 — 날짜를 누르면 바텀시트가 열려 기록이 없는 날은 `출근 등록하기` / `출근하기`, 기록이 있는 날은 `출근 취소 (미출근으로 변경)`, 미래 날짜는 등록 불가 안내만 표시 |
- 현장 일지 작성 화면의 **현장 사진**: `사진 추가` → 웹은 파일 선택 창, 휴대폰은 갤러리(여러 장 선택 가능)
  → 고른 사진을 **JPEG · 약 250KB 이하로 자동 압축**(긴 변 1024px) → 썸네일 미리보기와 개별 삭제(X)
  → 일지 저장 시 Firestore 사진 문서로 저장. 무료 Firebase(Spark)에서도 Cloud Storage 없이 동작합니다.
  관리자 대시보드의 `현장 사진` 섹션과 일지 상세에서도 실제 사진 썸네일이 보이고, 누르면 크게 볼 수 있습니다.
| 관리자 | 대시보드 | **상단 요약 `총 투입인원` · `작업 일수`**(전체/선택 현장 기준) → **일별 인원투입현황**(프로젝트 카드마다 `작업 N일 · 총 N명` 요약 + 그 현장의 날짜별 `12월 2일 (수) [오늘] 8명` 한 줄, 누르면 그날 그 현장 일지 상세) → **자재 사용내역**(프로젝트 카드 하나에 품목별 합산만: `시멘트 68포 · 철근 12톤 …`) → **현장 사진**(날짜별 썸네일, 누르면 크게 보기) → 오늘 직원별 출근 현황. 맨 위 우리 업체 카드와 현장 필터 칩(`전체` / 현장별)은 그대로 |
| 관리자 | 직원 출근 | **`‹ 2026년 12월 ›` 월 선택 바**(이전/다음 달, 이번 달에서는 다음 달 막힘 · `오늘` 버튼으로 이번 달 복귀) + 그 달 요약 KPI(직원 수 · 평균 출근일 · 총 출근일) + **직원별 출근일수 리스트**(이름·직책·오늘 출근 배지·최근 출근일·출근일수 막대, 오른쪽에 `20일` 큰 숫자, 출근일수 많은 순). 직원 카드를 누르면 그 달 **출근 날짜 목록**(날짜·요일·출근 시각)과 출근율 바텀시트 |
| 관리자 | 프로젝트 | 현장 목록(주소·상태 배지·일지/배정 인원·**시작일**), 카드를 누르면 상세 시트에서 **시작일(변경 가능) · 일별 출근 인원 · 배정 인원 추가·해제**, 완료 처리/되돌리기, 우하단 [+ 프로젝트 생성(시작일 선택, 기본 오늘)] |

## 하단 광고 배너 자리 (2026-12-02)

화면 맨 아래, **하단 NavigationBar 바로 아래(맨 밑)**에 광고 배너 자리를 고정했습니다. 직원 모드 · 관리자 모드
어느 탭에서도 같은 자리를 지키고, 로그인 · 가입 화면에는 넣지 않았습니다. 화면 내용(입력창 · 목록)은
탭 위쪽 영역에서만 그려지므로 배너가 내용을 가리지 않습니다. 배너는 `SafeArea` 로 아이폰 하단 홈 바
여백을 이어받습니다. (`lib/ad_banner.dart`)

- **지금 보이는 것** — 광고 ID 가 아직 비어 있어 `AD` 배지 + `광고 배너 영역 · 웹(AdSense) / 앱(AdMob) 연동 자리`
  미리보기가 나옵니다. 표준 모바일 배너(320x50) 느낌의 높이 52dp 이고, 폭이 좁으면 글자만 줄어들 뿐
  높이는 그대로입니다. (넓은 화면에서는 폭 520dp 까지만 늘어납니다)
- **광고 ID 는 한 곳에만** — `lib/ad_banner.dart` 의 **`AdConfig.current`** 에 넣습니다.

  | 항목 | 필드 | 형식 |
  | --- | --- | --- |
  | 웹 · AdSense 계정 ID | `webAdsenseClient` | `ca-pub-0000000000000000` |
  | 웹 · AdSense 광고 단위 | `webAdsenseSlot` | `1234567890` |
  | 앱 · Android AdMob 배너 | `androidAdMobBannerUnitId` | `ca-app-pub-.../...` |
  | 앱 · iOS AdMob 배너 | `iosAdMobBannerUnitId` | `ca-app-pub-.../...` |

- **직접 제휴 배너** — AdSense · AdMob 없이 지금 바로 쓸 수 있습니다. 같은 파일의 `directBanner` 에
  `headline`(굵은 문구) · `subline`(보조 문구) · `imageUrl`(배너 이미지 주소) · `linkUrl`(누르면 열 주소)를 넣으면
  미리보기 대신 그 배너가 표시됩니다. 링크는 웹에서 새 창으로 열리고, 열지 못하면 클립보드에 복사해 안내합니다.
- **미리보기 끄기** — `showPlaceholder: false` 로 두면 광고 ID 가 없을 때 배너가 자리를 차지하지 않습니다.
- **실제 광고 게재는 아직 연동 전입니다.** ID 를 넣은 다음 `AdBannerSlot` 안의
  `웹 AdSense 연동 지점`(AdSense 스크립트 + `HtmlElementView` 로 `<ins class="adsbygoogle">`) /
  `앱 AdMob 연동 지점`(`google_mobile_ads` 의 `BannerAd`) 주석 자리에 이어 붙이면 됩니다.
  AdSense 는 승인된 계정이 필요하고, AdMob 은 iOS/Android 폴더가 아직 없어
  `flutter create --platforms=ios,android` 로 플랫폼을 만든 뒤 붙일 수 있습니다.
- 테스트: `test/ad_banner_test.dart` — 직원 모드 · 관리자 모드 노출, NavigationBar 바로 아래 위치,
  아이폰 홈 바 여백(SafeArea)을 배너가 이어받는지,
  320 · 360dp 오버플로 없음, 글자 확대(1.5배) 시에도 높이 유지, 광고 ID 설정 · 미설정 · 직접 배너 · 미리보기 끔 동작.
  (배너 자리 64dp 때문에 360x800 화면의 [직원 출근] 목록에서 네 번째 직원부터는 스크롤해야 보입니다 —
  `test/admin_attendance_layout_test.dart` 도 스크롤 후 확인하도록 함께 고쳤습니다)

## 직원 관리자 권한 설정 (2026-12-02)

사업자가 우리 업체 직원에게 **관리자 화면을 열어 주는** 기능입니다.

- **들어가는 곳 2곳** (둘 다 사업자 계정에서만 보입니다)
  1. 관리자 모드 → 대시보드 맨 위 `우리 업체` 카드 안의 **`직원 관리자 권한 설정`** 버튼
  2. 우측 상단 프로필 아바타 → 프로필 시트의 **`직원 관리자 권한 설정`** 메뉴
- **권한 설정 시트**: 우리 업체 직원 목록(이름 · 직책 · 이메일 · `관리자`/`직원` 배지)과 직원별 `Switch`.
  스위치를 켜고 끄면 **즉시 저장**되고, 시트 위에 `○○ 님에게 관리자 권한을 주었습니다` 같은 상태 줄과 스낵바가 뜹니다.
  직원이 아직 없으면 `업체 코드로 직원이 가입하면 여기서 관리자 권한을 줄 수 있습니다` 안내가 나옵니다.
- **저장되는 값**: `users/{uid}.hasAdminAccess` (bool, 기본 `false`). `role` 은 `employee` 그대로 두므로
  권한을 받은 직원도 **직원 명단(출근 체크 · 프로젝트 인원 배정)에 그대로 남습니다.**
  사업자(`role: 'owner'`)는 이 값과 무관하게 항상 관리자 화면을 씁니다.
- **권한을 받은 직원의 화면**: 직원 모드가 기본으로 열리고, 상단에 `직원 모드 / 관리자 모드` 전환 탭이 생겨
  대시보드 · 직원 출근 · 프로젝트를 함께 씁니다. 본인 `users/{uid}` 문서를 `snapshots()` 로 구독하므로
  사업자가 스위치를 켜면 **새로고침 · 재로그인 없이** 탭이 열립니다. 권한을 거두면 그 자리에서 직원 화면만 남습니다.
  (권한 설정 버튼은 사업자만 볼 수 있어, 관리자 권한을 받은 직원도 다른 직원의 권한은 바꿀 수 없습니다.)
- 데모 업체에서도 그대로 해 볼 수 있습니다 — `김대표 · 관리자` 로 들어가 김민수에게 권한을 주면
  `김민수 · 직원` 데모 계정에도 전환 탭이 열립니다. (메모리에만 반영)

## 관리자 대시보드 구성 (2026-12-02)

프로젝트 상세와 같은 흐름(총 인원 → 일별 인원 → 자재 · 사진)을 관리자 대시보드 한 화면에 위에서 아래로 정리했습니다.
맨 위 `우리 업체` 카드와 `직원 관리자 권한 설정` 버튼은 그대로이고, 그 아래 **현장 선택 칩(`전체` / 현장별)** 이
아래 모든 숫자와 목록의 범위를 정합니다. (칩을 고르면 요약 · 일별 · 자재 · 사진이 모두 그 현장 기준으로 바뀝니다)

1. **상단 요약 카드**
   - `총 투입인원` — 일지에 기록된 **날짜별 투입 인원의 합(연인원)**. 아래 줄에 `오늘 출근 N명`을 함께 표시.
     하남 8+7=15명 · 판교 4+3=7명 · 서초 2명처럼 더하며, 프로젝트 카드의 `총 N명`과 항상 같은 값입니다.
     (예전에는 일지에 등장한 **고유 이름 수**를 세서 날짜 줄의 인원수와 달랐습니다)
   - `작업 일수` — 일지가 기록된 날짜 수(`N일`)와 그 기간(`11.28 ~ 12.02 · 일지 N건`).
   - 그 아래 보조 지표 한 줄: `진행 프로젝트 N건 · 등록 일지 N건 · 오늘 출근 N명`.
2. **일별 인원투입현황 — 프로젝트별** — 프로젝트 카드 한 장마다
   카드 상단에 프로젝트명 · 상태 배지 · `작업 N일 · 총 N명` 요약을 두고,
   그 아래에 그 현장의 **날짜별 투입 인원**을 최신순으로 한 줄씩 보여 줍니다
   (`12월 2일 (수)` + `[오늘]` + 오른쪽 `8명` 배지 — 인원 이름은 넣지 않아 한 줄로 깔끔합니다).
   카드는 최근에 인원이 기록된 현장부터 정렬되고, 날짜 줄을 누르면 그 현장 그날 일지 상세
   (일지가 여러 건이면 목록)가 열립니다.  
   인원 집계는 프로젝트 상세와 같은 `AppState.dailyWorkforceForProject` — 한 현장 안에서는 일지의 투입 인원과
   이름 인원 중 큰 값을 쓰고, 아직 일지가 없는 오늘은 배정 인원이 `배정 N명`으로 보입니다.
3. **자재 사용내역 — 프로젝트별 한 블록** — 프로젝트 카드 하나에 그 현장에서 쓴 자재를
   품목·단위별로 **합산한 칩만** 모아 보여 줍니다 (`시멘트 68포 · 철근 12톤 · 합판 30장 · 모래 3.5톤`).
   일지별로 길게 나열하지 않아, 현장별 자재 규모를 한눈에 비교할 수 있습니다.
4. **현장 사진** — 날짜별로 모은 썸네일 그리드. 누르면 기존 크게 보기 다이얼로그가 열립니다.
5. **오늘 직원별 출근 현황** — 기존과 같습니다.

기존 `현장 일지 피드`(날짜별 일지 카드 목록)는 위 구조에 합쳐 없앴습니다 — 일지 내용은 일별 인원투입현황의
줄을 눌러 같은 상세 시트로 보고, 자재 · 사진은 각 섹션에서 바로 보입니다.

## 출근과 인원 배정 흐름

- **출근에는 현장을 고르지 않습니다.** 직원은 날짜·이름·출근 상태와 `출근하기` 버튼만 보고 출근을 기록합니다.
  (`AttendanceRecord` 에는 `projectId` 가 없고, 출근 시각(`checkIn`)만 남깁니다. 퇴근 기록은 두지 않습니다.)
- **출근은 하루 한 번, 날짜를 골라 등록할 수 있습니다.** 월간 달력에서 날짜를 누르면 바텀시트가 열려
  그 날짜의 출근 기록을 확인하고, 기록이 없으면 `출근 등록하기` 로 빠진 출근을 등록합니다.
  (오늘은 현재 시각, 지난 날짜는 09:00 으로 채워집니다. 미래 날짜는 등록할 수 없습니다.)
  등록 즉시 달력 점·이 달 근무 일수·관리자 대시보드 수치에 함께 반영됩니다.
- **출근 완료한 날짜는 다시 눌러 취소할 수 있습니다.** 달력에서 초록 점이 있는 날짜를 누르면
  바텀시트에 `출근 취소 (미출근으로 변경)` 버튼이 나오고, 오늘 날짜는 상단 히어로 카드의
  `출근 취소` 로도 되돌릴 수 있습니다. 확인 대화상자에서 한 번 더 확인하면 `AppState.cancelCheckIn`
  이 그 날짜 기록을 지우고, 달력 점·이 달 근무 일수·오늘 출근 인원 KPI 가 즉시 바뀝니다.
  (출근 체크 화면에는 오늘의 출근 현황 카드와 달력 아래 상세 카드를 두지 않아, 히어로 카드와 달력만 남습니다.)
- **현장별 인원은 프로젝트에서 배정합니다.** 관리자 모드 → 프로젝트 → 카드를 누르면 상세 시트가 열리고,
  `+ 인원 배정` 으로 회사 직원 목록에서 골라 넣거나, 배정된 이름 칩의 `×` 로 뺍니다.
  배정값은 `Project.assignedEmployeeNames` 에 들어가고 `AppState.toggleProjectMember` 로 바꿉니다.
- **프로젝트 상세 위쪽에 시작일이 나옵니다.** 총 투입인원 지표(등록 일지 · 총 투입인원)는 그대로 두고
  바로 아래 `시작일 2026.09.01 (화)` 줄과 `변경` 버튼을 두었습니다. `변경`을 누르면 한국어 연·월·일
  선택 대화상자가 열려 시작일을 고칠 수 있고, 목록 카드의 `시작 …` 배지에도 바로 반영됩니다.
  프로젝트를 만들 때도 `시작일`(기본값 오늘)을 고를 수 있습니다. (`Project.startDate`,
  `AppState.updateProjectStartDate` — 시작일이 없던 예전 문서는 createdAt → 첫 일지 날짜 순으로 채워 보여 줍니다.)
- **프로젝트 상세 아래에는 일별 출근 인원이 나옵니다.** 현장 일지를 날짜별로 묶어 최근 날짜부터
  `2026년 12월 2일 (수) · 일지 1건 · 이름 4명 기록 · [8명]` 처럼 **날짜(요일)와 큰 인원수 배지**로 보여 주고,
  그 날 투입된 이름을 아래 칩으로 나열합니다. 인원수는 일지에 적힌 투입 인원(`workerCount`)과
  이름이 등록된 사람 중 큰 값을 써서, 이름을 다 적지 않고 총 인원만 올린 일지도 숫자가 맞습니다.
  (`AppState.dailyWorkforceForProject` — 일지 작성자 + 투입 인원 기준, 일지가 아직 없는 오늘은 배정 인원으로
  한 줄을 만듭니다. 그래서 일지를 저장하거나 인원을 배정하면 일별 인원에도 바로 반영됩니다.)
- **직원별 월별 출근일수는 관리자 모드 [직원 출근] 탭에서 봅니다.** 달을 골라 직원마다 그 달 출근일수를
  한 줄씩 비교하고, 직원 카드를 누르면 그 달 출근 날짜(요일·출근 시각)와 출근율을 확인합니다.
  출근일수 막대는 그 달 평일 수(이번 달은 오늘까지의 평일)를 기준으로 그려집니다.
  직원 모드에서 출근을 등록하거나 취소하면 이 리스트의 출근일수·오늘 배지·요약 KPI 가 즉시 바뀝니다.
  (`AppState.workedDayCountInMonth` / `workedDaysInMonth` / `employeeNamesForMonth`)
- **배정 인원은 일지에 자동으로 채워집니다.** 직원 모드 → 현장 일지 목록에서 배정된 현장을 눌러 들어가면 그 현장의 배정 인원이
  투입 인원 기본값으로 들어오고, `배정 인원 N명 불러오기` 버튼으로 언제든 다시 불러올 수 있습니다.
  회사 직원이 아닌 외부 인력은 기존처럼 이름을 직접 입력해 추가합니다.
- **현장 일지는 목록 → 작성 두 화면입니다.** 직원 모드 → 현장 일지 탭의 첫 화면은 진행 중인 현장 리스트이고,
  카드를 누르면 그 현장이 정해진 일지 작성 화면(`SiteLogEntryScreen`)이 새 화면으로 열립니다.
  상단 뒤로가기(←)로 목록으로 돌아오고, 저장한 일지는 목록의 `일지 N건` · `오늘 일지 작성됨` 과
  작성 화면 하단 `이 현장의 최근 일지` 에 바로 반영됩니다.

데모 사업자(`김대표 · 관리자`)로 들어오면 상단의 `직원 모드 / 관리자 모드` SegmentedButton 으로 한 화면에서 양쪽을
바로 테스트할 수 있습니다. (데모 직원 `김민수` 계정에는 이 전환 탭이 없습니다)
직원 모드에서 저장한 일지는 관리자 대시보드에 즉시 나타납니다.

## 현장 일지 자재 단위 · 투입 인원 (2026-12-02)

- **자재 단위는 `개`가 기본이고, 면적은 `m`로 적습니다.** (`kMaterialUnits` / `kDefaultMaterialUnit`)
  단위 목록은 `개 · 포 · 장 · m · 톤 · kg · 롤 · 대` 이고, 예전 목록에 있던 `㎡(m²)` 는 뺐습니다.
  자재명 · 수량만 넣고 추가하면 `시멘트 10개` 처럼 `개`로 들어갑니다.
- **직원 칩을 해제하면 투입 인원이 바로 1명 줄어듭니다.** (`workerCountAfterToggle`)
  - 칩을 켜면 이름이 등록된 인원보다 모자라지 않게 늘어납니다.
  - 칩을 끄면 1명 줄고, 남은 이름 수 아래로는 내려가지 않습니다. (예전에는 늘기만 하고 줄지 않았음)
  - `+` 로 직접 늘려 둔 인원은 그대로 두므로, 5명에서 한 명을 빼면 4명입니다. 최소 1명은 남습니다.
- **모바일 웹(iOS Safari)에서 입력창을 한 번만 눌러도 키보드가 올라옵니다.** (`web/index.html`)
  - 원인: `index.html` 의 viewport meta 가 주석 처리되어 있어 iOS Safari 가 앱을 980px 데스크톱 폭으로
    먼저 그렸고, 그 때문에 남는 약 350ms 탭 지연으로 입력창 포커스가 사용자 제스처 밖에서 실행되어
    키보드가 첫 탭에 올라오지 않았습니다. (flutter/flutter#129324, #190487 — 모든 입력창에 공통으로 나타남)
  - 수정: `<meta name="viewport" content="width=device-width, initial-scale=1.0">` 를 실제 태그로 두고,
    `html, body` 에 `touch-action: manipulation`(두 번 탭 확대 대기 제거) · `-webkit-text-size-adjust: 100%` ·
    `overscroll-behavior: none`(당겨서 새로고침 방지)을 넣었습니다. 로그인 · 관리자 화면 · 일지 작성의
    모든 `TextField` 에 함께 적용되는 공용 수정입니다. (`viewport-fit=cover` 는 SafeArea 배치를 바꾸지 않으려고 넣지 않았습니다)

## 현장 일지 중복 표시 수정 (2026-12-04)

제보: "일지 저장을 하면 두개가 저장되" — 일지 한 건을 저장하면 같은 일지가 목록에 **두 줄**로 보였습니다.

- **원인은 Firestore 문서가 두 건 생기는 것이 아니라, 같은 일지를 두 번 그리는 것이었습니다.**
  일지 저장 버튼은 하나이고 연타 방지(`_saving`)도 있어 문서는 1건만 생깁니다(id 도 마이크로초 단위).
  그런데 저장 코드가 Firestore 쓰기를 **await 한 뒤** `logs.add(log)` 로 목록에 붙였고,
  `daily_logs` 실시간 구독은 쓰기가 기기에 적용되는 즉시(수십 ms) 그 일지를 이미 목록에 넣어 둡니다.
  `set()` 의 Future 는 서버 응답 뒤(수백 ms)에 끝나므로 그 사이에 같은 id 가 한 번 더 들어갔습니다.
  서버 확인 뒤에는 문서 내용이 그대로라 구독이 다시 불리지 않아(기본 `includeMetadataChanges: false`)
  다음 변경 전까지 두 줄이 남았고, 현장 카드의 `일지 N건`·대시보드 건수도 그만큼 부풀었습니다.
  (출근 체크는 로컬 추가가 쓰기보다 먼저라 이 문제가 없었습니다 — 일지만 순서가 반대였습니다)
- **수정**: `upsertSiteLog(logs, log)` — 같은 id 면 그 자리를 새 내용으로 바꾸고, 없으면 뒤에 붙입니다.
  일지 저장 두 경로(`addSiteLog`·`addSiteLogWithPhotoUpload`)가 이 함수를 쓰고, 구독 쪽
  `_applyCloudLogs` 에도 같은 id 행을 건너뛰는 방어 코드를 넣었습니다.
- **테스트**: `test/site_log_duplicate_save_test.dart` — 구독이 먼저 넣은 경우 · 저장 코드가 먼저 넣은 경우 ·
  같은 id 교체, 저장 버튼 연타 시 1건, 최근 일지 목록에 한 줄.

## 현장 일지 중복 표시 수정 (2026-12-04)

제보: "일지 저장을 하면 두개가 저장되" — 일지 한 건을 저장하면 같은 일지가 목록에 **두 줄**로 보였습니다.

- **원인은 Firestore 문서가 두 건 생기는 것이 아니라, 같은 일지를 두 번 그리는 것이었습니다.**
  일지 저장 버튼은 하나이고 연타 방지(`_saving`)도 있어 문서는 1건만 생깁니다(id 도 마이크로초 단위).
  그런데 저장 코드가 Firestore 쓰기를 **await 한 뒤** `logs.add(log)` 로 목록에 붙였고,
  `daily_logs` 실시간 구독은 쓰기가 기기에 적용되는 즉시(수십 ms) 그 일지를 이미 목록에 넣어 둡니다.
  `set()` 의 Future 는 서버 응답 뒤(수백 ms)에 끝나므로 그 사이에 같은 id 가 한 번 더 들어갔습니다.
  서버 확인 뒤에는 문서 내용이 그대로라 구독이 다시 불리지 않아(기본 `includeMetadataChanges: false`)
  다음 변경 전까지 두 줄이 남았고, 현장 카드의 `일지 N건`·대시보드 건수도 그만큼 부풀었습니다.
  (출근 체크는 로컬 추가가 쓰기보다 먼저라 이 문제가 없었습니다 — 일지만 순서가 반대였습니다)
- **수정**: `upsertSiteLog(logs, log)` — 같은 id 면 그 자리를 새 내용으로 바꾸고, 없으면 뒤에 붙입니다.
  일지 저장 두 경로(`addSiteLog`·`addSiteLogWithPhotoUpload`)가 이 함수를 쓰고, 구독 쪽
  `_applyCloudLogs` 에도 같은 id 행을 건너뛰는 방어 코드를 넣었습니다.
- **테스트**: `test/site_log_duplicate_save_test.dart` — 구독이 먼저 넣은 경우 · 저장 코드가 먼저 넣은 경우 ·
  같은 id 교체, 저장 버튼 연타 시 1건, 최근 일지 목록에 한 줄.

## 현장 일지 수정 · 삭제 (2026-12-05)

요청: "일지 수정 삭제 기능 만들어줘"

- **수정** — 일지 작성 화면 아래 `이 현장의 최근 일지` 목록에서 각 줄 오른쪽의 **연필(수정)** 버튼을 누르면,
  그 일지의 날짜 · 투입 인원(직원 칩 · 인원 수) · 자재 내역 · 현장 사진 · 작업 내용이 **그대로 채워진 수정 화면**이
  열립니다. 제목이 `현장 일지 수정`, 저장 버튼이 `수정 저장`으로 바뀝니다.
  - 저장하면 **같은 일지 문서**(`daily_logs/{logId}`)를 고칩니다 — 새 일지가 생기지 않아 현장 카드의 `일지 N건`이 늘지 않습니다.
  - 작성자(`author`) · 작성 시각(`createdAt`)은 처음 쓴 사람 그대로 남습니다.
  - 사진은 기존 사진을 유지한 채 **새로 고른 사진만** `photos` 서브컬렉션에 올리고, 화면에서 뺀 사진의 문서는
    일지 저장이 끝난 뒤에 지웁니다. (먼저 지우면 저장이 실패했을 때 사진만 잃을 수 있습니다)
  - 사진 업로드가 실패하면 원래 일지는 그대로 두고 한국어 안내를 띄웁니다.
- **삭제** — 최근 일지 줄의 **휴지통(삭제)** 버튼 → `이 일지를 삭제할까요?` 확인 대화상자(현장 · 날짜 · 작성자 · 인원 ·
  사진 N장 함께 삭제 안내) → `삭제`.
  - Firestore `daily_logs/{logId}` 문서와 그 아래 `photos` 사진 문서를 **모두** 지웁니다.
  - 지우면 목록에서 바로 빠지고, 현장 카드의 `일지 N건` 과 대시보드 `총 투입인원` · `작업 일수` · 자재 합산 ·
    현장 사진이 같은 목록에서 계산되므로 함께 줄어듭니다.
- **관리자 대시보드에서도** — 일별 인원투입현황의 날짜 줄을 눌러 연 일지 상세 시트 아래에 `일지 수정` · `일지 삭제`
  버튼이 있습니다. 수정은 같은 수정 화면으로 열리고, 삭제는 상세 시트가 닫히면서 목록에 반영됩니다.
- **권한** — `firestore.rules` 는 `daily_logs` · `photos` 모두 **같은 업체 구성원**에게 read/write 를 허용하고 있어
  규칙 변경 없이 동작합니다. (일지에는 작성자 이름만 저장하고 uid 는 두지 않아 "작성자 본인만" 규칙은 세울 수 없습니다 —
  필요하면 `authorUid` 필드를 추가해야 합니다)
- **테스트**: `test/site_log_edit_delete_test.dart` (8건) — 수정 시 건수 · 작성 정보 유지와 사진 변경분,
  삭제 시 목록 · 일지 건수 · 총 투입인원 감소, 최근 일지에서 수정 화면 열기/취소/삭제 확인,
  관리자 대시보드 상세 시트의 수정 · 삭제 동선.

## Firebase 연동 (2026-12-01)

| 항목 | 내용 |
| --- | --- |
| 프로젝트 | `smart-site-app-5aae6` (웹 앱) — `lib/firebase_options.dart` |
| 패키지 | `firebase_core` · `firebase_auth` · `cloud_firestore` · `image_picker` · `image`(사진 압축) |
| 로그인 | 이메일 · 비밀번호(6자 이상). 한국어 오류 문구(이메일 중복, 비밀번호 6자 미만, 로그인 실패, 없는 업체 코드 등) |
| 실시간 | 업체 자료 4개를 `snapshots()` 로 구독 — 새로고침 · 다른 탭 변경도 바로 반영 |
| 사진 | `image_picker` 로 고른 사진을 `image` 패키지로 **JPEG · 약 250KB 이하**로 압축해 Firestore 사진 문서(`base64`)로 저장 (Storage 미사용 — 무료 Spark 요금제 호환) |

### Firestore 구조

```
company_codes/{code}                     { companyId, name, createdAt }   ← 업체 코드 색인 (공개 읽기 · 이름만)
companies/{companyId}                    { name, code, ownerName, ownerUid, businessNumber, createdAt }
users/{uid}                              { uid, email, name, role: 'owner'|'employee', companyId, jobTitle, hasAdminAccess, createdAt }
companies/{companyId}/projects/{id}      { name, address, client, startDate, status, assignedEmployeeNames }
companies/{companyId}/attendance/{id}    { employeeName, checkIn }
companies/{companyId}/daily_logs/{id}    { projectId, date, author, workerCount, workerNames, materials, photoCount, photoLabels, photos[], memo, createdAt }
companies/{companyId}/daily_logs/{logId}/photos/{photoId}
                                         { base64, label, order, createdAt }   ← 사진 1장 = 문서 1개
```

### 사진 저장 구조 (Firestore · Cloud Storage 미사용)

무료 Firebase(Spark) 요금제는 Cloud Storage 를 쓸 수 없어서(firebase_storage 제거), 사진을
**Firestore 문서**로 저장합니다. Firestore 문서 하나는 1MB 를 넘을 수 없으므로:

- 고른 사진은 `lib/photo_codec.dart` 의 `compressPhotoToJpeg()` 가 어떤 형식이든 디코딩 → EXIF 회전 반영
  → 긴 변 1024px 축소 → 품질 82→32 사다리 → 필요하면 해상도 추가 축소로 **JPEG · 약 250KB 이하**로 만듭니다.
  (image_picker 에도 `maxWidth/maxHeight: 1024, imageQuality: 70` 을 주지만, 웹 브라우저는 이 옵션을
  무시하므로 앱에서 한 번 더 압축합니다)
- **일지 문서는 메타데이터만** 가집니다 — `photoCount`, `photoLabels`, `photos[]`(id · caption · paletteIndex · hasPhoto).
  사진 본문(base64)은 일지 문서에 절대 넣지 않습니다. (1MB 한도 회피)
- 사진 본문은 `companies/{companyId}/daily_logs/{logId}/photos/{photoId}` 에 **사진 1장당 문서 1개**로
  `{ base64, label, order, createdAt }` 필드에 저장합니다. base64 로 약 340KB → 문서 한도에 여유가 큽니다.
- 일지 저장 순서: 사진 문서들 → 일지 문서. 중간에 실패하면 이미 쓴 사진 문서를 되돌리고 한국어 안내를 띄웁니다.
- 읽기: 일지 목록을 구독하면 `photoCount > 0` 인 일지의 `photos` 서브컬렉션을 `order` 순으로 읽어
  `SitePhoto(bytes: base64Decode(...), label: ...)` 로 복원하고, 한 번 읽은 일지는 메모리에 캐싱합니다
  (`AppState._logPhotoCache`) — 그래서 **새로고침(F5) 후에도 썸네일과 크게 보기가 그대로** 뜹니다.
- 화면에서는 `SitePhoto.bytes`(압축된 JPEG) → 예전 문서의 `SitePhoto.url`(Storage 주소) 순으로 보여 주고,
  둘 다 없으면 예전처럼 팔레트 샘플 카드를 그립니다. 예전 문서(`photos` 배열 · `photoUrls` 만 있는 일지)도 그대로 열립니다.
- 데모 체험은 Firestore 에 쓰지 않고 메모리 바이트로만 미리보기합니다.
- Firestore 오류는 한국어로 안내합니다(권한 · 문서 크기 1MB 초과 · 네트워크 · 무료 사용량 초과 등).
- 무료(Spark) 요금제 한도 참고: 저장 1GiB · 하루 읽기 5만 건 · 쓰기 2만 건. 사진 1장이 약 250KB(base64 문서 약 340KB)
  이므로 **약 3,000장**까지 저장할 수 있고, 한 번에 일지 1건 + 사진 N장이면 N+1번 쓰기가 소모됩니다.
  사진을 많이 쓰게 되면 Blaze(종량제) 전환 또는 Storage 사용을 검토하세요.

- 직원 목록: `users` 컬렉션에서 `where('companyId', isEqualTo: companyId)` 구독
- 직원 가입: 공개 색인 `company_codes/{code}` 문서를 읽어 업체를 확인합니다. (로그인 전에도 확인되도록
  대표자 이름 · 사업자등록번호는 색인에 넣지 않습니다 — 업체 문서 `companies` 는 같은 업체 로그인 사용자만 읽기)
- 데모 체험은 이 컬렉션들을 전혀 건드리지 않습니다(메모리 시드만 사용).

### 보안 규칙 (2026-12-02 · 실사용 규칙 게시 완료)

Firestore 규칙은 **테스트 모드가 아니라 실사용 규칙**으로 바뀌었습니다. 규칙 원본은 저장소의
`firestore.rules`, Firebase CLI 로 다시 게시할 때는 `firebase deploy --only firestore:rules` 입니다.
(콘솔 → Firestore → 규칙 탭에 게시된 내용도 같은 규칙입니다)

- **비로그인 차단** — 업체 코드 색인(`company_codes`)의 `get` 만 공개이고, 나머지는 모두 `request.auth != null`.
- **업체 코드는 이름만** — 색인에는 `companyId` · `name` 만 있어, 코드를 아는 사람도 대표자 이름 · 사업자등록번호는 볼 수 없습니다.
- **업체 단위 격리** — `companies/{companyId}` 와 그 아래 현장 · 출근 · 일지 · 사진은
  `users/{uid}.companyId` 가 같은 로그인 사용자만 읽고 씁니다. (`companies` 목록 조회는 막음)
- **계정** — `users/{uid}` 는 본인 문서만 만들 수 있고, 같은 업체 직원 목록만 조회됩니다.
  본인 문서에서 `companyId` · `role` 은 바꿀 수 없고, 사업자는 같은 업체 직원의 `hasAdminAccess` 만 켜고 끌 수 있습니다.
- **업체 문서** — 새 업체는 `ownerUid` 가 본인일 때만 만들 수 있고, 수정 · 삭제는 그 업체 사업자만.

## 다음 단계에서 이어 붙일 지점

1. ~~Firebase~~ — 완료. `AppState` 의 `checkIn`, `addSiteLog`, `addProject`, `toggleProjectStatus`,
   `toggleProjectMember` 가 실제로 Firestore 에 쓰고, 구독(`snapshots`)이 화면을 다시 맞춥니다.
   보안 규칙은 실사용 규칙으로 게시했습니다(`## Firebase 연동` 의 `### 보안 규칙`). 다음은 업체 코드
   발급을 트랜잭션으로 바꿔 동시 가입 시 중복을 막는 일입니다.
2. ~~image_picker~~ — 완료. `사진 추가` 버튼이 `image_picker`(`maxWidth/maxHeight: 1024, imageQuality: 70`)로
   사진을 고르고, `image` 패키지로 JPEG · 약 250KB 이하로 압축해 Firestore 사진 문서(`photos/{photoId}`)로 남깁니다.
   (테스트에서는 `PhotoPickerService.override` 로 가짜 사진을 넣습니다)
3. **한국어 달력** — `showDatePicker` 는 기본이 영어입니다. `pubspec.yaml` 에 `flutter_localizations`
   를 넣고 `MaterialApp` 에 `localizationsDelegates` / `supportedLocales: [Locale('ko')]` 를 지정하세요.
4. **로그인 · 권한** — 지금은 `AppState.currentEmployee` 가 '김민수'로 고정되어 있습니다.

## 참고

- Flutter 3.50 기준 `dart analyze` 오류 0건입니다. (`analysis_options.yaml` 의 flutter_lints include 경고와
  `material_ui` 안내(info) 3건은 이전부터 있던 것입니다)
- 위젯 테스트: `flutter test` — 관리자 [직원 출근] 탭이 좁은 휴대폰 폭(360dp)·넓은 화면에서
  오버플로 없이 그려지고, 직원 카드를 누르면 출근 날짜 시트가 열리는지 확인합니다.
  (`test/admin_attendance_layout_test.dart`)
- 사진 테스트: `test/photo_upload_test.dart` — 사진 두 장 첨부 → JPEG 압축 · 썸네일 · 개별 삭제 → 저장 시 초기화,
  저장한 사진이 관리자 대시보드 `현장 사진` 섹션에 보이고 탭하면 크게 보기 다이얼로그가 열리는지,
  Firestore `photos` + `photoUrls` 호환 변환과 사진 저장 오류 한국어 문구를 확인합니다.
- 대시보드 테스트: `test/admin_dashboard_test.dart` — 상단 `총 투입인원`(24명 = 하남 15 + 판교 7 + 서초 2) · `작업 일수`(4일),
  일별 인원투입현황이 프로젝트 카드별로 묶여 카드 요약(`작업 2일 · 총 15명`)과 날짜별 인원 한 줄(하남 오늘 8명 · 어제 7명, 판교 오늘 4명 · 그저께 3명)이
  보이는지(날짜 줄에 이름이 붙지 않는지 포함), 자재 사용내역이 프로젝트별 블록으로 합산되는지(하남 시멘트 68포 · 철근 12톤, 판교 목재 25장 · 철근 4톤),
  현장 사진 9장 렌더링, 현장 필터를 고르면 그 프로젝트 카드·자재만 남는지, 카드의 날짜 줄을 누르면 일지 상세가 열리는지,
  좁은 폭(360dp)에서 끝까지 스크롤해도 오버플로가 없는지 확인합니다.
- 일지 자재 단위 테스트: `test/site_log_material_unit_test.dart` — 단위 목록에 `m` 가 있고 `㎡(m²)` 가 없으며
  중복이 없는지, 일지 작성 화면의 자재 단위 기본값이 `개`이고 단위를 고르지 않고 추가하면 `시멘트 10개` 로 들어가는지 확인합니다.
- 일지 투입 인원 테스트: `test/site_log_worker_count_test.dart` — 직원 칩을 해제하면 총 인원이 바로 1명 줄고
  (3명 → 2명 → 1명), 다시 선택하면 이름 수만큼 늘어나며, 직접 늘려 둔 5명에서는 1명만 줄어 4명이 되는지 확인합니다.
- 사진 압축 · 직렬화 테스트: `test/photo_codec_test.dart` — 1600×1200 사진이 JPEG · 250KB 이하 · 긴 변 1024 로
  줄어드는지, 사진 문서 필드(`base64 · label · order · createdAt`) 왕복, 일지 문서에 사진 본문(base64)이
  들어가지 않는지(photoCount · photoLabels 만), 서브컬렉션 사진과 메타데이터 합치기를 확인합니다.
- Flutter 3.47 이후 `package:flutter/material.dart` 가 `package:material_ui/material_ui.dart` 로
  대체 예정이라 info 수준 안내가 뜹니다. 기능은 그대로 동작하며, 나중에 옮기면 됩니다.
