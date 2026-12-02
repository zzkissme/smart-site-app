// 광고 배너의 링크를 여는 함수 — 웹에서는 새 창, 그 밖(테스트 · 네이티브)에서는
// 열지 못했다고 알려 줍니다(false). 조건부 import 로 실제 구현을 고릅니다.
//
//   웹   : ad_link_opener_web.dart   (dart:js_interop → window.open)
//   그 밖 : ad_link_opener_stub.dart
import 'ad_link_opener_stub.dart'
    if (dart.library.js_interop) 'ad_link_opener_web.dart' as implementation;

/// [url] 을 새 창에서 엽니다. 열었으면 true, 열지 못했으면 false.
/// (http · https 주소만 엽니다)
Future<bool> openAdLink(String url) => implementation.openAdLink(url);
