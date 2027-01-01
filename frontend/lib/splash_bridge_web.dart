import 'dart:js_interop';
@JS('infernosFlutterReady') external void _ready();
void notifyFlutterReady() {
  // Also works when a previous HTML shell has not yet been upgraded.
  try {
    _ready();
  } catch (_) {}
}
