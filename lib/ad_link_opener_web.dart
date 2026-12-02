// 웹용 — 브라우저 새 창(window.open)으로 광고 링크를 엽니다.
// dart:js_interop 은 Flutter SDK 에 들어 있어 추가 패키지가 필요 없습니다.
import 'dart:js_interop';

@JS('window.open')
external JSAny? _windowOpen(JSString url, JSString target);

Future<bool> openAdLink(String url) async {
  final String trimmed = url.trim();
  if (!trimmed.startsWith('https://') && !trimmed.startsWith('http://')) {
    return false;
  }
  try {
    final JSAny? opened = _windowOpen(trimmed.toJS, '_blank'.toJS);
    return opened != null;
  } catch (_) {
    return false;
  }
}
