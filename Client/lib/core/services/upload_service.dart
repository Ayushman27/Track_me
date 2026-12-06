import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../network/api_service.dart';

final uploadServiceProvider = Provider<UploadService>((ref) {
  final apiService = ref.watch(apiServiceProvider);
  return UploadService(apiService);
});

class UploadService {
  final ApiService _apiService;

  UploadService(this._apiService);

  /// Uploads a single file to the server.
  /// Returns the upload response data containing the URL.
  Future<Map<String, dynamic>> uploadFile(File file) async {
    final fileName = file.path.split('/').last;
    final formData = FormData.fromMap({
      'file': await MultipartFile.fromFile(
        file.path,
        filename: fileName,
      ),
    });

    final response = await _apiService.post(
      '/upload',
      data: formData,
    );

    if (response.data is Map && response.data['success'] == true) {
      final resData = response.data['data'];
      return resData is Map<String, dynamic> ? resData : {'url': resData.toString()};
    } else {
      final msg = response.data is Map ? response.data['message']?.toString() : response.data?.toString();
      throw Exception(msg ?? 'Failed to upload file');
    }
  }

  /// Uploads multiple files and returns a list of upload results.
  Future<List<Map<String, dynamic>>> uploadMultipleFiles(List<File> files) async {
    final results = <Map<String, dynamic>>[];
    for (final file in files) {
      final result = await uploadFile(file);
      results.add(result);
    }
    return results;
  }
}
