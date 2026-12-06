import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/api_service.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

final locationRemoteDatasourceProvider = Provider<LocationRemoteDatasource>((ref) {
  return LocationRemoteDatasource(ref.read(apiServiceProvider));
});

class LocationRemoteDatasource {
  LocationRemoteDatasource(this._apiService);
  final ApiService _apiService;

  Future<void> sendLocationUpdate({
    required double latitude,
    required double longitude,
    required double accuracy,
    double batteryPercentage = 100.0,
    String networkStatus = 'ONLINE',
  }) async {
    try {
      await _apiService.post(
        '/employee/locations/update',
        data: {
          'latitude': latitude,
          'longitude': longitude,
          'accuracy': accuracy,
          'batteryPercentage': batteryPercentage,
          'networkStatus': networkStatus,
          'timestamp': DateTime.now().toUtc().toIso8601String(),
        },
      );
    } catch (e) {
      debugPrint('Location update error: $e');
    }
  }

  Future<List<Map<String, dynamic>>> getLocationHistory({
    String? employeeId,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      final start = startDate ?? DateTime.now();
      final startIso = DateTime(start.year, start.month, start.day, 0, 0, 0).toUtc().toIso8601String();
      final endIso = DateTime(start.year, start.month, start.day, 23, 59, 59).toUtc().toIso8601String();

      final response = await _apiService.get(
        '/employee/locations/history',
        queryParameters: {
          if (employeeId != null && employeeId.isNotEmpty) 'employeeId': employeeId,
          'startDate': startIso,
          'endDate': endIso,
        },
      );

      final data = response.data['data'];
      if (data is List) {
        return data.cast<Map<String, dynamic>>();
      }
      return [];
    } on DioException catch (e) {
      debugPrint('Location history fetch error: $e');
      return [];
    } catch (e) {
      debugPrint('Unexpected location history error: $e');
      return [];
    }
  }
}
