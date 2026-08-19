/// Backend endpoint configuration.
///
/// Override the base URL at run time with:
///   flutter run --dart-define=API_BASE_URL=http://192.168.1.20:4000
///
/// Notes for local dev:
///   - Android emulator reaches the host machine at 10.0.2.2 (not localhost).
///   - iOS simulator can use localhost.
///   - A physical device needs your machine's LAN IP.
class ApiConfig {
  static const String baseUrl =
      String.fromEnvironment('API_BASE_URL', defaultValue: 'http://localhost:4000');

  /// WebSocket URL derived from [baseUrl] (http->ws, https->wss), path `/ws`.
  static String get wsUrl {
    final uri = Uri.parse(baseUrl);
    final scheme = uri.scheme == 'https' ? 'wss' : 'ws';
    return '$scheme://${uri.authority}/ws';
  }
}
