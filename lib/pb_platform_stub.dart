// 웹이 아닌 환경(위젯 테스트 · VM)용 구현.
//
// · 저장소는 메모리에만 둡니다. (테스트가 실제 브라우저 없이 돌아가도록)
// · 주소 이동 · 실시간 구독은 하지 않습니다.
import 'pb_platform.dart' show RealtimeConnection;

final Map<String, String> _memory = <String, String>{};

String? readStored(String key) => _memory[key];

void writeStored(String key, String value) => _memory[key] = value;

void removeStored(String key) => _memory.remove(key);

String currentHref() => '';

void replaceHref(String url) {}

void assignHref(String url) {}

RealtimeConnection openRealtime(
  String url,
  List<String> eventNames,
  void Function(String event, String payload) onEvent,
  void Function() onError,
) =>
    RealtimeConnection(() {});
