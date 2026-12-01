Future<String> installApp() async => 'Native application: installation is managed by your device.';
Future<String> notifications(String base, bool enable) async => 'Web push is available in the installed web app only.';
Future<String> appStatus() async => '{"installed":true,"canInstall":false,"ios":false,"alerts":"unsupported"}';
