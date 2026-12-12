import 'dart:js_interop';

@JS('sessionStorage')
external _Storage get _storage;

extension type _Storage(JSObject _) implements JSObject {
  external JSString? getItem(JSString key);
  external void setItem(JSString key, JSString value);
  external void removeItem(JSString key);
}

const _name = 'wanderstamp.pending-request.v1';
String? _fallback;

String? read() {
  try {
    return _storage.getItem(_name.toJS)?.toDart ?? _fallback;
  } catch (_) {
    return _fallback;
  }
}

void write(String value) {
  _fallback = value;
  try {
    _storage.setItem(_name.toJS, value.toJS);
  } catch (_) {
    // Storage can be blocked. The current page still retains the key.
  }
}

void clear() {
  _fallback = null;
  try {
    _storage.removeItem(_name.toJS);
  } catch (_) {
    // No persistent storage is available.
  }
}
