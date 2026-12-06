import 'package:latlong2/latlong.dart';

class OrganizationSettings {
  final String name;
  final String address;
  final LatLng coordinates;
  final double geofenceRadius; // in meters
  final List<int> workingDays; // 1-7 (Mon-Sun)
  final String officeStartTime; // "HH:mm"
  final String officeEndTime; // "HH:mm"
  final String breakStartTime;
  final String breakEndTime;
  final String timeZone;
  final List<DateTime> holidays;

  OrganizationSettings({
    required this.name,
    required this.address,
    required this.coordinates,
    required this.geofenceRadius,
    required this.workingDays,
    required this.officeStartTime,
    required this.officeEndTime,
    required this.breakStartTime,
    required this.breakEndTime,
    required this.timeZone,
    required this.holidays,
  });

  OrganizationSettings copyWith({
    String? name,
    String? address,
    LatLng? coordinates,
    double? geofenceRadius,
    List<int>? workingDays,
    String? officeStartTime,
    String? officeEndTime,
    String? breakStartTime,
    String? breakEndTime,
    String? timeZone,
    List<DateTime>? holidays,
  }) {
    return OrganizationSettings(
      name: name ?? this.name,
      address: address ?? this.address,
      coordinates: coordinates ?? this.coordinates,
      geofenceRadius: geofenceRadius ?? this.geofenceRadius,
      workingDays: workingDays ?? this.workingDays,
      officeStartTime: officeStartTime ?? this.officeStartTime,
      officeEndTime: officeEndTime ?? this.officeEndTime,
      breakStartTime: breakStartTime ?? this.breakStartTime,
      breakEndTime: breakEndTime ?? this.breakEndTime,
      timeZone: timeZone ?? this.timeZone,
      holidays: holidays ?? this.holidays,
    );
  }
}
