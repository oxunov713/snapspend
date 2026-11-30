/// Build-time settings. Pass the server address when running or building:
///
///   flutter run --dart-define=API_URL=http://192.168.1.10:8080
///
/// The default is the host machine as seen from the Android emulator.
abstract final class AppConfig {
  static const apiUrl = String.fromEnvironment('API_URL', defaultValue: 'http://10.0.2.2:8080');
}
