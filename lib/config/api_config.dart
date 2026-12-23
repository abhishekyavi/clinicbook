/// Where the app finds the clinic backend (`abhishekyavi/brightsmile-backend`).
///
/// Defaults to the deployed dev backend on Cloud Run. Override at build time:
/// `flutter run --dart-define=API_BASE_URL=http://localhost:8080` (backend on
/// this machine), `http://10.0.2.2:8080` (Android emulator), or
/// `--dart-define=USE_DEMO_DATA=true` (no backend, in-memory data).
abstract final class ApiConfig {
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue:
        'https://brightsmile-backend-dev-674105999007.asia-south1.run.app',
  );

  static const bool useDemoData = bool.fromEnvironment('USE_DEMO_DATA');
}
