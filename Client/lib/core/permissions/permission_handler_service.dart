/// Placeholder permission service for Sprint 1.
/// Full location permission enforcement (AUTH-005) is implemented in Sprint 2
/// when GPS tracking is activated.
///
/// Will use: permission_handler package (add to pubspec in Sprint 2)
class PermissionHandlerService {
  /// Checks and requests location permission.
  /// Returns true if 'Always Allow' (background) permission is granted.
  Future<bool> requestLocationPermission() async {
    // TODO Sprint 2: implement with permission_handler
    // Required: LocationAlways (background) per AUTH-005
    return true;
  }

  /// AUTH-006: Detects if a VPN is active.
  /// Returns true if VPN is detected (app should block).
  Future<bool> isVpnActive() async {
    // TODO Sprint 2: implement VPN detection
    // Android: NetworkCapabilities.NET_CAPABILITY_NOT_VPN
    // iOS: NEVPNManager or network interface inspection
    return false;
  }
}
