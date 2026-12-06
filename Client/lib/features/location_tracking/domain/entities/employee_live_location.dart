import 'package:latlong2/latlong.dart';

class EmployeeLiveLocation {
  final String id;
  final String employeeId;
  final String fullName;
  final String department;
  final String designation;
  final String phoneNumber;
  final LatLng position;
  final String address;
  final DateTime lastUpdated;
  final int batteryPercentage;
  final String networkStatus;
  final bool isLive;
  final String statusLabel;

  EmployeeLiveLocation({
    required this.id,
    required this.employeeId,
    required this.fullName,
    required this.department,
    required this.designation,
    required this.phoneNumber,
    required this.position,
    required this.address,
    required this.lastUpdated,
    required this.batteryPercentage,
    required this.networkStatus,
    required this.isLive,
    required this.statusLabel,
  });

  String get initials {
    if (fullName.isEmpty) return 'EM';
    final parts = fullName.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return parts[0].substring(0, parts[0].length >= 2 ? 2 : 1).toUpperCase();
  }
}
