import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../core/network/dio_client.dart';
import '../models/user.dart';

class AuthRepository {
  AuthRepository({required this.client, required this.storage});

  final DioClient client;
  final FlutterSecureStorage storage;

  Future<AppUser> login({required String email, required String password}) async {
    try {
      final response = await client.dio.post<Map<String, dynamic>>(
        '/auth/login',
        data: {
          'email': email.trim(),
          'password': password,
        },
      );
      final data = response.data!;
      final token = data['token'] as String;
      final user = AppUser.fromJson(data['user'] as Map<String, dynamic>);
      await storage.write(key: DioClient.tokenStorageKey, value: token);
      return user;
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }

  Future<AppUser> registerLead({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      final response = await client.dio.post<Map<String, dynamic>>(
        '/auth/register-lead',
        data: {
          'name': name.trim(),
          'email': email.trim(),
          'password': password,
        },
      );
      final data = response.data!;
      final token = data['token'] as String;
      final user = AppUser.fromJson(data['user'] as Map<String, dynamic>);
      await storage.write(key: DioClient.tokenStorageKey, value: token);
      return user;
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }

  Future<AppUser?> restoreSession() async {
    final token = await storage.read(key: DioClient.tokenStorageKey);
    if (token == null || token.isEmpty) {
      return null;
    }
    try {
      final response = await client.dio.get<Map<String, dynamic>>('/me');
      return AppUser.fromJson(response.data!['user'] as Map<String, dynamic>);
    } catch (_) {
      await storage.delete(key: DioClient.tokenStorageKey);
      return null;
    }
  }

  Future<void> logout() async {
    await storage.delete(key: DioClient.tokenStorageKey);
  }
}
