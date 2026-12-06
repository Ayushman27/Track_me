import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:dio/dio.dart';
import '../../domain/entities/location_history_entity.dart';
import '../../../notifications/presentation/providers/notifications_provider.dart';
import '../../../dashboard/presentation/providers/settings_provider.dart';
import '../../data/repositories/location_repository.dart';
import '../../domain/entities/employee_live_location.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/constants/api_endpoints.dart';

class LocationNotifier extends StateNotifier<CurrentLocationState> {
  LocationNotifier(this.ref) : super(CurrentLocationState(
    currentPosition: const LatLng(28.5700, 77.3200),
    address: 'Fetching live location...',
    status: LocationStatus.moving,
    isGpsEnabled: true,
    permissionStatus: 'Granted',
    lastUpdate: DateTime.now(),
    accuracy: 5.2,
    speed: 0.0,
  )) {
    _startRealDeviceLocationTracking();
    _startPeriodicLocationPosting();
  }

  final Ref ref;
  Timer? _positionUploadTimer;
  StreamSubscription<Position>? _positionSubscription;
  DateTime? _lastGeocodeTime;
  LatLng? _lastGeocodePosition;

  @override
  void dispose() {
    _positionSubscription?.cancel();
    _positionUploadTimer?.cancel();
    super.dispose();
  }

  void _startPeriodicLocationPosting() {
    _positionUploadTimer = Timer.periodic(const Duration(minutes: 90), (_) {
      _sendLocationToBackend();
    });
  }

  void _sendLocationToBackend() {
    try {
      ref.read(locationRepositoryProvider).sendLocationUpdate(
        latitude: state.currentPosition.latitude,
        longitude: state.currentPosition.longitude,
        accuracy: state.accuracy,
      );
    } catch (e) {
      debugPrint('Error uploading location to backend: $e');
    }
  }

  void _startRealDeviceLocationTracking() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        setGpsEnabled(false);
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          setPermissionStatus('Denied');
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        setPermissionStatus('DeniedForever');
        return;
      }

      setPermissionStatus('Granted');
      setGpsEnabled(true);

      Position position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );
      _updateFromPosition(position);

      _positionSubscription = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 5,
        ),
      ).listen((Position position) {
        _updateFromPosition(position);
      });
    } catch (e) {
      debugPrint('Geolocator error: $e');
    }
  }

  void _updateFromPosition(Position pos) {
    final settings = ref.read(organizationSettingsProvider);
    final officeCoords = settings.coordinates;
    final radius = settings.geofenceRadius;
    final posLatLng = LatLng(pos.latitude, pos.longitude);
    
    final distance = const Distance().as(LengthUnit.Meter, posLatLng, officeCoords);
    
    LocationStatus newStatus;
    if (distance <= radius) {
      newStatus = LocationStatus.office;
    } else {
      newStatus = distance > 1000 ? LocationStatus.home : LocationStatus.moving;
    }

    state = state.copyWith(
      currentPosition: posLatLng,
      address: 'Lat: ${pos.latitude.toStringAsFixed(4)}, Lng: ${pos.longitude.toStringAsFixed(4)}',
      accuracy: pos.accuracy,
      speed: pos.speed,
      lastUpdate: DateTime.now(),
      status: newStatus,
      isGpsEnabled: true,
      permissionStatus: 'Granted',
    );
    _sendLocationToBackend();
    _reverseGeocode(pos.latitude, pos.longitude);
  }

  Future<void> _reverseGeocode(double lat, double lng) async {
    final now = DateTime.now();
    if (_lastGeocodeTime != null && 
        now.difference(_lastGeocodeTime!).inSeconds < 15) {
      // Throttle Nominatim API requests
      return;
    }
    
    if (_lastGeocodePosition != null) {
      final distance = const Distance().as(LengthUnit.Meter, LatLng(lat, lng), _lastGeocodePosition!);
      if (distance < 15) {
        // Position has not changed significantly, skip geocoding
        return;
      }
    }

    _lastGeocodeTime = now;
    _lastGeocodePosition = LatLng(lat, lng);

    try {
      final dio = Dio();
      final response = await dio.get(
        'https://nominatim.openstreetmap.org/reverse',
        queryParameters: {
          'lat': lat,
          'lon': lng,
          'format': 'json',
          'accept-language': 'en',
        },
        options: Options(headers: {'User-Agent': 'Track_me_App/1.0'}),
      );
      if (response.data != null && response.data['display_name'] != null) {
        final address = response.data['display_name'].toString();
        state = state.copyWith(address: address);
      }
    } catch (e) {
      debugPrint('Reverse geocoding error: $e');
    }
  }

  void updateLocation(LatLng position, String address, LocationStatus status) {
    final oldStatus = state.status;
    state = state.copyWith(
      currentPosition: position,
      address: address,
      status: status,
      lastUpdate: DateTime.now(),
    );

    _sendLocationToBackend();

    if (oldStatus != status) {
      if (status == LocationStatus.office) {
        ref.read(notificationsProvider.notifier).triggerEvent(
          NotificationEvent.checkIn,
          customDescription: 'Entered office premises.',
        );
      } else {
        ref.read(notificationsProvider.notifier).triggerEvent(
          NotificationEvent.outsideOffice,
          customDescription: 'Left office premises.',
        );
      }
    }
  }

  void setGpsEnabled(bool enabled) {
    if (state.isGpsEnabled != enabled) {
      state = state.copyWith(isGpsEnabled: enabled);
      if (!enabled) {
        ref.read(notificationsProvider.notifier).triggerEvent(
          NotificationEvent.gpsDisabled,
          customDescription: 'GPS has been disabled. Location tracking might be inaccurate.',
        );
      }
    }
  }

  void setPermissionStatus(String status) {
    state = state.copyWith(permissionStatus: status);
    if (status == 'Denied') {
      state = state.copyWith(status: LocationStatus.unavailable);
    }
  }

  void setLocationUnavailable() {
    state = state.copyWith(status: LocationStatus.unavailable);
  }

  Future<void> refreshLocation() async {
    await Future.delayed(const Duration(seconds: 1));
    if (state.isGpsEnabled && state.permissionStatus == 'Granted') {
      _simulateMovement();
    }
  }

  void _simulateMovement() {
    if (!state.isGpsEnabled) return;

    final settings = ref.read(organizationSettingsProvider);
    final officeCoords = settings.coordinates;
    final radius = settings.geofenceRadius;

    final oldStatus = state.status;

    final newLat = state.currentPosition.latitude + (0.0001);
    final newLng = state.currentPosition.longitude + (0.0001);
    final newPos = LatLng(newLat, newLng);
    
    final distance = const Distance().as(LengthUnit.Meter, newPos, officeCoords);
    
    LocationStatus newStatus;
    if (distance <= radius) {
      newStatus = LocationStatus.office;
    } else {
      newStatus = distance > 1000 ? LocationStatus.home : LocationStatus.moving;
    }

    state = state.copyWith(
      currentPosition: newPos,
      address: 'Lat: ${newLat.toStringAsFixed(4)}, Lng: ${newLng.toStringAsFixed(4)}',
      lastUpdate: DateTime.now(),
      status: newStatus,
    );

    _sendLocationToBackend();
    _reverseGeocode(newLat, newLng);

    if (newStatus != oldStatus) {
      ref.read(locationHistoryProvider.notifier).addEntry(
        LocationHistoryEntity(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          position: LatLng(newLat, newLng),
          address: state.address,
          timestamp: DateTime.now(),
          status: newStatus,
          accuracy: state.accuracy,
          speed: state.speed,
        ),
      );
    }
  }
}

final locationProvider = StateNotifierProvider<LocationNotifier, CurrentLocationState>((ref) {
  return LocationNotifier(ref);
});

class CurrentLocationState {
  final LatLng currentPosition;
  final String address;
  final LocationStatus status;
  final bool isGpsEnabled;
  final String permissionStatus;
  final DateTime lastUpdate;
  final double accuracy;
  final double speed;

  CurrentLocationState({
    required this.currentPosition,
    required this.address,
    required this.status,
    required this.isGpsEnabled,
    required this.permissionStatus,
    required this.lastUpdate,
    required this.accuracy,
    required this.speed,
  });

  CurrentLocationState copyWith({
    LatLng? currentPosition,
    String? address,
    LocationStatus? status,
    bool? isGpsEnabled,
    String? permissionStatus,
    DateTime? lastUpdate,
    double? accuracy,
    double? speed,
  }) {
    return CurrentLocationState(
      currentPosition: currentPosition ?? this.currentPosition,
      address: address ?? this.address,
      status: status ?? this.status,
      isGpsEnabled: isGpsEnabled ?? this.isGpsEnabled,
      permissionStatus: permissionStatus ?? this.permissionStatus,
      lastUpdate: lastUpdate ?? this.lastUpdate,
      accuracy: accuracy ?? this.accuracy,
      speed: speed ?? this.speed,
    );
  }
}

final selectedHistoryDateProvider = StateProvider<DateTime>((ref) => DateTime.now());

class LocationHistoryNotifier extends StateNotifier<AsyncValue<List<LocationHistoryEntity>>> {
  LocationHistoryNotifier(this.ref) : super(const AsyncValue.loading()) {
    fetchHistory();
  }

  final Ref ref;

  Future<void> fetchHistory({String? employeeId, DateTime? date}) async {
    state = const AsyncValue.loading();
    try {
      final repository = ref.read(locationRepositoryProvider);
      final targetDate = date ?? ref.read(selectedHistoryDateProvider);
      final history = await repository.getLocationHistory(
        employeeId: employeeId,
        date: targetDate,
      );
      state = AsyncValue.data(history);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }

  void addEntry(LocationHistoryEntity entry) {
    final current = state.value ?? [];
    state = AsyncValue.data([entry, ...current]);
  }
}

final locationHistoryProvider = StateNotifierProvider<LocationHistoryNotifier, AsyncValue<List<LocationHistoryEntity>>>((ref) {
  return LocationHistoryNotifier(ref);
});

final filteredLocationHistoryProvider = Provider<AsyncValue<List<LocationHistoryEntity>>>((ref) {
  return ref.watch(locationHistoryProvider);
});

final adminAllLocationsProvider = FutureProvider<List<EmployeeLiveLocation>>((ref) async {
  try {
    final dio = ref.read(apiClientProvider).dio;
    final response = await dio.get(ApiEndpoints.adminLocationsCurrent);
    
    if (response.data != null && response.data['success'] == true) {
      final List? dataList = response.data['data'];
      if (dataList != null) {
        final List<EmployeeLiveLocation> locations = [];
        for (var item in dataList) {
          final locationData = item['location'];
          if (locationData == null) continue; // Skip employees with no location record
          
          final double lat = (locationData['latitude'] as num).toDouble();
          final double lng = (locationData['longitude'] as num).toDouble();
          final DateTime lastUpdated = DateTime.parse(locationData['timestamp']).toLocal();
          final int battery = (locationData['batteryPercentage'] as num?)?.toInt() ?? 100;
          final String netStatus = locationData['networkStatus'] ?? 'ONLINE';
          
          // Determine if live (updated within 15 minutes)
          final isLive = DateTime.now().difference(lastUpdated).inMinutes.abs() < 15;
          
          locations.add(
            EmployeeLiveLocation(
              id: item['employeeId'] ?? '',
              employeeId: item['employeeId'] ?? '',
              fullName: '${item['firstName'] ?? ''} ${item['lastName'] ?? ''}'.trim(),
              department: item['department'] ?? 'N/A',
              designation: item['designation'] ?? 'N/A',
              phoneNumber: item['phoneNumber'] ?? '',
              position: LatLng(lat, lng),
              address: locationData['address'] ?? 'Live location: ${lat.toStringAsFixed(4)}, ${lng.toStringAsFixed(4)}',
              lastUpdated: lastUpdated,
              batteryPercentage: battery,
              networkStatus: netStatus,
              isLive: isLive,
              statusLabel: isLive ? 'Active' : 'Offline',
            ),
          );
        }
        return locations;
      }
    }
    return [];
  } catch (e) {
    debugPrint('Error fetching admin all locations: $e');
    return [];
  }
});
