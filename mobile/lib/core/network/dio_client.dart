import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../constants/api_config.dart';

class ApiException implements Exception {
  ApiException(this.message, {this.statusCode, this.code});

  final String message;
  final int? statusCode;
  final String? code;

  @override
  String toString() => message;
}

class DioClient {
  DioClient({
    required this.storage,
    this.onUnauthorized,
  }) {
    dio = Dio(
      BaseOptions(
        baseUrl: ApiConfig.baseUrl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 15),
        headers: {'Content-Type': 'application/json'},
      ),
    );

    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await storage.read(key: tokenStorageKey);
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
        onError: (error, handler) async {
          final status = error.response?.statusCode;
          final path = error.requestOptions.path;
          if (status == 401 && !path.contains('/auth/login')) {
            await storage.delete(key: tokenStorageKey);
            onUnauthorized?.call();
          }
          handler.next(error);
        },
      ),
    );
  }

  static const String tokenStorageKey = 'jwt_token';

  late final Dio dio;
  final FlutterSecureStorage storage;
  void Function()? onUnauthorized;

  static ApiException mapError(Object error) {
    if (error is ApiException) return error;
    if (error is DioException) {
      final status = error.response?.statusCode;
      final data = error.response?.data;
      if (data is Map<String, dynamic>) {
        final errObj = data['error'];
        if (errObj is Map<String, dynamic>) {
          final details = errObj['details'];
          if (details is List && details.isNotEmpty) {
            final first = details.first;
            if (first is Map<String, dynamic> && first['message'] is String) {
              return ApiException(
                first['message'] as String,
                statusCode: status,
                code: errObj['code'] as String?,
              );
            }
          }
          if (errObj['message'] is String) {
            return ApiException(
              errObj['message'] as String,
              statusCode: status,
              code: errObj['code'] as String?,
            );
          }
        }
      }
      if (error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.receiveTimeout ||
          error.type == DioExceptionType.connectionError) {
        return ApiException(
          'Unable to reach the server. Check that the backend is running.',
          statusCode: status,
        );
      }
      return ApiException('Request failed (${status ?? 'network error'})', statusCode: status);
    }
    return ApiException(error.toString());
  }
}
