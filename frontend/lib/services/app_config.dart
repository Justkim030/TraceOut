class AppConfig {
  static const String _defaultBaseUrl = 'http://10.50.70.109:8000/api/v1';
  static String get apiBaseUrl {
    final override = const String.fromEnvironment('API_BASE_URL');
    return override.isEmpty ? _defaultBaseUrl : override;
  }
  static String get dashboardStatsUrl => '$apiBaseUrl/houses/dashboard_stats/';
}
