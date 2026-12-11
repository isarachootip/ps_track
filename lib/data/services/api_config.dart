class ApiConfig {
  const ApiConfig._();

  /// Override at build time with:
  /// `flutter build apk --dart-define=API_BASE_URL=https://api.yourdomain.com`
  static const String defaultBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:4000',
  );
}
