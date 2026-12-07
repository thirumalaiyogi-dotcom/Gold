import 'dart:js_interop';

@JS('stmPushLink')
external void _link(JSString mobile, JSString pin);

void webPushLink(String mobile, String pin) {
  try {
    _link(mobile.toJS, pin.toJS);
  } catch (_) {}
}
