import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../../../location_tracking/domain/entities/location_history_entity.dart';

final employeeCurrentLocationProvider = FutureProvider.family<LocationHistoryEntity?, String>((ref, employeeId) async {
  try {
    final dio = ref.read(apiClientProvider).dio;
    final response = await dio.get(ApiEndpoints.adminLocationEmployeeById(employeeId));

    if (response.data != null && response.data['success'] == true) {
      final payload = response.data['data'];
      if (payload != null) {
        return LocationHistoryEntity.fromJson(payload);
      }
    }
    return null;
  } catch (e) {
    print('Error fetching employee location: $e');
    return null;
  }
});
