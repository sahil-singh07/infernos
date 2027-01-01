import 'dart:js_interop';
@JS('infernosInstall') external JSPromise<JSString> _install();
@JS('infernosNotifications') external JSPromise<JSString> _notifications(
  JSString base,
  JSBoolean enable
);
Future<String> installApp() async => (await _install().toDart).toDart;
Future<String> notifications(String base, bool enable) async => (
  await _notifications(base.toJS, enable.toJS).toDart
).toDart;
@JS('infernosStatus') external JSPromise<JSString> _status();
Future<String> appStatus() async => (await _status().toDart).toDart;
