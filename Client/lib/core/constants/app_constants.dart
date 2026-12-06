/// Core application-level constants for Track_me.
/// Do NOT store sensitive values (API keys, secrets) here.
/// Use environment config or secure storage for those.
class AppConstants {
  AppConstants._();

  // ── App Meta ──────────────────────────────────────────────
  static const String appName = 'Track_me';
  static const String appVersion = '1.0.0';
  static const String companyName = 'Humantech Solutions India Pvt. Ltd.';

  // ── API ───────────────────────────────────────────────────
  static const String apiVersion = '/api/v1';
  static const Duration connectTimeout = Duration(seconds: 30);
  static const Duration receiveTimeout = Duration(seconds: 30);
  static const Duration sendTimeout = Duration(seconds: 30);

  // ── Auth ──────────────────────────────────────────────────
  /// Minutes before token expiry to trigger proactive refresh (AUTH-003)
  static const int tokenRefreshBeforeExpiryMinutes = 15;
  static const int maxLoginAttempts = 5;
  static const int otpLength = 6;
  static const Duration otpExpiry = Duration(minutes: 10);
  static const Duration sessionExpiry = Duration(hours: 24);

  // ── Pagination ────────────────────────────────────────────
  static const int defaultPageSize = 20;
  static const int maxPageSize = 100;
}
