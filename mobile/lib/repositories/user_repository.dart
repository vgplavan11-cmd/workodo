import '../core/network/dio_client.dart';
import '../models/user.dart';

class UserRepository {
  UserRepository({required this.client});

  final DioClient client;

  Future<List<AppUser>> listUsers() async {
    try {
      final response = await client.dio.get<Map<String, dynamic>>('/users');
      final list = response.data!['users'] as List<dynamic>;
      return list.map((e) => AppUser.fromJson(e as Map<String, dynamic>)).toList();
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }

  Future<AppUser> createMember({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      final response = await client.dio.post<Map<String, dynamic>>(
        '/users',
        data: {
          'name': name.trim(),
          'email': email.trim(),
          'password': password,
          'role': 'TEAM_MEMBER',
        },
      );
      return AppUser.fromJson(response.data!['user'] as Map<String, dynamic>);
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }
}
