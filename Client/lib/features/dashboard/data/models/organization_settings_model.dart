import 'package:latlong2/latlong.dart';
import '../../domain/entities/organization_settings.dart';

class OrganizationSettingsModel extends OrganizationSettings {
  OrganizationSettingsModel({
    required super.name,
    required super.address,
    required super.coordinates,
    required super.geofenceRadius,
    required super.workingDays,
    required super.officeStartTime,
    required super.officeEndTime,
    required super.breakStartTime,
    required super.breakEndTime,
    required super.timeZone,
    required super.holidays,
  });

  factory OrganizationSettingsModel.fromJson(Map<String, dynamic> json) {
    final profile = json['organizationProfile'] as Map<String, dynamic>? ?? {};
    final officeLocations = json['officeLocations'] as List<dynamic>? ?? [];
    final firstOffice = officeLocations.isNotEmpty ? officeLocations[0] as Map<String, dynamic> : {};
    
    final workingHours = (json['workingHours'] as String? ?? "09:00-18:00").split('-');
    final startTime = workingHours.length > 0 ? workingHours[0] : "09:00";
    final endTime = workingHours.length > 1 ? workingHours[1] : "18:00";

    final holidaysJson = json['holidayCalendar'] as List<dynamic>? ?? [];

    return OrganizationSettingsModel(
      name: profile['name'] ?? 'Humantech Solutions',
      address: profile['address'] ?? 'Sector 21, Noida, Uttar Pradesh',
      coordinates: LatLng(
        (firstOffice['lat'] as num?)?.toDouble() ?? 28.5700,
        (firstOffice['lng'] as num?)?.toDouble() ?? 77.3200,
      ),
      geofenceRadius: (firstOffice['radius'] as num?)?.toDouble() ?? 200.0,
      workingDays: List<int>.from(profile['workingDays'] ?? [1, 2, 3, 4, 5]),
      officeStartTime: startTime,
      officeEndTime: endTime,
      breakStartTime: profile['breakStartTime'] ?? '13:00',
      breakEndTime: profile['breakEndTime'] ?? '14:00',
      timeZone: profile['timeZone'] ?? 'IST',
      holidays: holidaysJson.map((h) => DateTime.parse(h['date'])).toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'workingHours': '$officeStartTime-$officeEndTime',
      'officeLocations': [
        {
          'name': 'Main Office',
          'lat': coordinates.latitude,
          'lng': coordinates.longitude,
          'radius': geofenceRadius,
        }
      ],
      'holidayCalendar': holidays.map((h) => {'name': 'Holiday', 'date': h.toIso8601String()}).toList(),
      'organizationProfile': {
        'name': name,
        'address': address,
        'workingDays': workingDays,
        'breakStartTime': breakStartTime,
        'breakEndTime': breakEndTime,
        'timeZone': timeZone,
      },
    };
  }
}
