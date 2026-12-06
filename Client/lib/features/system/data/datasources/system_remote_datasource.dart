import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:track_me/core/constants/api_endpoints.dart';
import 'package:track_me/core/network/api_service.dart';

final systemRemoteDatasourceProvider = Provider<SystemRemoteDatasource>((ref) {
  return SystemRemoteDatasource(ref.read(apiServiceProvider));
});

class SystemRemoteDatasource {
  SystemRemoteDatasource(this._apiService);
  final ApiService _apiService;

  Future<bool> checkHealth() async {
    try {
      // ApiClient adds /api/v1 by default, so we use isExternal to hit the root
      final response = await _apiService.get(
        ApiEndpoints.health,
        isExternal: true,
      );
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }
}
