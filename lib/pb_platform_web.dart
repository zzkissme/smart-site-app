// 웹용 — 브라우저 저장소(localStorage), 주소 이동, Server-Sent Events.
import 'dart:js_interop';

import 'package:web/web.dart' as web;

import 'pb_platform.dart' show RealtimeConnection;

String? readStored(String key) => web.window.localStorage.getItem(key);

void writeStored(String key, String value) =>
    web.window.localStorage.setItem(key, value);

void removeStored(String key) => web.window.localStorage.removeItem(key);

String currentHref() => web.window.location.href;

void replaceHref(String url) => web.window.history.replaceState(null, '', url);

void assignHref(String url) => web.window.location.href = url;

RealtimeConnection openRealtime(
  String url,
  List<String> eventNames,
  void Function(String event, String payload) onEvent,
  void Function() onError,
) {
  final web.EventSource stream = web.EventSource(url);
  for (final String name in eventNames) {
    stream.addEventListener(
      name,
      ((web.MessageEvent event) {
        final String data = event.data.dartify()?.toString() ?? '';
        onEvent(name, data);
      }).toJS,
    );
  }
  stream.onerror = ((web.Event event) => onError()).toJS;
  return RealtimeConnection(() {
    stream.close();
  });
}
