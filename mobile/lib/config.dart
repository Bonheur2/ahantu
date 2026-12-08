/// Default server address shown on the sign-in screen. Override at build time:
///   flutter run --dart-define=API_BASE_URL=https://your-app.onrender.com
const String kDefaultBaseUrl = String.fromEnvironment('API_BASE_URL', defaultValue: '');
