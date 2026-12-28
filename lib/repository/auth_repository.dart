import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthRepository {
  static const String _apiBaseUrl = String.fromEnvironment('API_BASE_URL');
  static const String _tokenKey = 'emoodie_auth_token';

  final Dio _dio = Dio(BaseOptions(
    baseUrl: _apiBaseUrl,
    connectTimeout: const Duration(seconds: 12),
    receiveTimeout: const Duration(seconds: 15),
    headers: const {'Accept': 'application/json'},
  ));

  Future<Map<String, dynamic>> register(String email, String password) =>
      _authenticate('/api/auth/register', email, password);

  Future<Map<String, dynamic>> login(String email, String password) =>
      _authenticate('/api/auth/login', email, password);

  Future<Map<String, dynamic>> _authenticate(String path, String email, String password) async {
    _ensureConfigured();
    try {
      final response = await _dio.post<Map<String, dynamic>>(path, data: {
        'email': email.trim(),
        'password': password,
      });
      final data = response.data ?? <String, dynamic>{};
      final token = data['token'] as String?;
      if (token == null || token.isEmpty) throw Exception('The server did not return a sign-in token.');
      final preferences = await SharedPreferences.getInstance();
      await preferences.setString(_tokenKey, token);
      return Map<String, dynamic>.from(data['user'] as Map);
    } on DioException catch (error) {
      final message = error.response?.data is Map
          ? (error.response!.data as Map)['error']?.toString()
          : null;
      throw Exception(message ?? 'Could not reach Emoodie. Check that the backend is running.');
    }
  }

  Future<Map<String, dynamic>?> restoreSession() async {
    _ensureConfigured();
    final preferences = await SharedPreferences.getInstance();
    final token = preferences.getString(_tokenKey);
    if (token == null) return null;
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/api/auth/me',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );
      return Map<String, dynamic>.from(response.data?['user'] as Map);
    } on DioException {
      await preferences.remove(_tokenKey);
      return null;
    }
  }

  Future<void> logout() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(_tokenKey);
  }

  void _ensureConfigured() {
    if (_apiBaseUrl.isEmpty) {
      throw StateError('API_BASE_URL is missing. Start Flutter with --dart-define=API_BASE_URL=http://localhost:3000');
    }
  }
}
