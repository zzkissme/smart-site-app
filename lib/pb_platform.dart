// 브라우저(웹) 기능 묶음 — 조건부 import 로 실제 구현을 고릅니다.
//
//   웹   : pb_platform_web.dart   (package:web → localStorage · location · EventSource)
//   그 밖 : pb_platform_stub.dart (테스트 · VM — 메모리 저장소, 실시간 없음)
import 'pb_platform_stub.dart'
    if (dart.library.js_interop) 'pb_platform_web.dart' as implementation;

/// 로그인 토큰처럼 새로고침 뒤에도 남겨야 하는 작은 문자열을 저장합니다.
String? readStored(String key) => implementation.readStored(key);

void writeStored(String key, String value) => implementation.writeStored(key, value);

void removeStored(String key) => implementation.removeStored(key);

/// 지금 화면의 주소 (쿼리 포함)
String currentHref() => implementation.currentHref();

/// 주소만 바꾸고 새로 불러오지 않습니다. (로그인 리디렉션 흔적 지우기)
void replaceHref(String url) => implementation.replaceHref(url);

/// 주소로 이동합니다. (Google 로그인 화면으로)
void assignHref(String url) => implementation.assignHref(url);

/// 실시간(SSE) 구독 핸들 — close() 로 연결을 닫습니다.
class RealtimeConnection {
  RealtimeConnection(this._close);

  final void Function() _close;

  void close() => _close();
}

/// Server-Sent Events 연결을 엽니다.
/// [onEvent] 는 (이벤트 이름, data 문자열) 을 받습니다.
RealtimeConnection openRealtime(
  String url,
  List<String> eventNames,
  void Function(String event, String payload) onEvent,
  void Function() onError,
) =>
    implementation.openRealtime(url, eventNames, onEvent, onError);
