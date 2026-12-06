/// Represents the JWT token pair returned by the backend on login.
class AuthTokenEntity {
  const AuthTokenEntity({
    required this.accessToken,
    required this.refreshToken,
    required this.expiresAt,
  });

  final String accessToken;
  final String refreshToken;
  final DateTime expiresAt;

  bool get isExpired => DateTime.now().isAfter(expiresAt);

  /// Returns true if token should be refreshed proactively (AUTH-003: 15 min before expiry)
  bool get shouldRefreshSoon {
    final threshold = expiresAt.subtract(const Duration(minutes: 15));
    return DateTime.now().isAfter(threshold);
  }
}
