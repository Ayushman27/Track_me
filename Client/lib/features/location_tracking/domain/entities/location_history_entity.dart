import 'package:latlong2/latlong.dart';

enum LocationStatus {
  moving,
  stationary,
  office,
  home,
  offline,
  unavailable;

  String get label {
    switch (this) {
      case LocationStatus.moving: return 'Moving';
      case LocationStatus.stationary: return 'Stationary';
      case LocationStatus.office: return 'At Office';
      case LocationStatus.home: return 'At Home';
      case LocationStatus.offline: return 'Offline';
      case LocationStatus.unavailable: return 'Location Unavailable';
    }
  }
}

class LocationHistoryEntity {
  final String id;
  final LatLng position;
  final String address;
  final DateTime timestamp;
  final LocationStatus status;
  final double accuracy;
  final double? speed;

  const LocationHistoryEntity({
    required this.id,
    required this.position,
    required this.address,
    required this.timestamp,
    required this.status,
    required this.accuracy,
    this.speed,
  });

  factory LocationHistoryEntity.fromJson(Map<String, dynamic> json) {
    final lat = (json['latitude'] as num?)?.toDouble() ?? (json['lat'] as num?)?.toDouble() ?? 0.0;
    final lng = (json['longitude'] as num?)?.toDouble() ?? (json['lng'] as num?)?.toDouble() ?? 0.0;
    final statusStr = json['status']?.toString().toLowerCase() ?? '';
    
    LocationStatus status = LocationStatus.stationary;
    if (statusStr.contains('office')) {
      status = LocationStatus.office;
    } else if (statusStr.contains('moving')) {
      status = LocationStatus.moving;
    } else if (statusStr.contains('home')) {
      status = LocationStatus.home;
    } else if (statusStr.contains('offline')) {
      status = LocationStatus.offline;
    }

    return LocationHistoryEntity(
      id: json['id']?.toString() ?? '',
      position: LatLng(lat, lng),
      address: json['address']?.toString() ?? json['locationName']?.toString() ?? '',
      timestamp: json['timestamp'] != null ? DateTime.tryParse(json['timestamp'].toString()) ?? DateTime.now() : DateTime.now(),
      status: status,
      accuracy: (json['accuracy'] as num?)?.toDouble() ?? 10.0,
      speed: (json['speed'] as num?)?.toDouble(),
    );
  }
}
