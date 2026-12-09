import 'package:dio/dio.dart';

/// Talks only to our own API. Spotify credentials live on the server and are
/// never bundled into the Flutter web, Android, or iOS application.
class SpotifyRepository {
  static const String _apiBaseUrl = String.fromEnvironment('API_BASE_URL');

  final Dio _dio = Dio(
    BaseOptions(
      baseUrl: _apiBaseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 20),
      headers: const {'Accept': 'application/json'},
    ),
  );

  Future<Response<dynamic>> getAlbumTracks(String albumId) {
    _ensureConfigured();
    return _dio.get<dynamic>('/api/albums/$albumId/tracks');
  }

  Future<Response<dynamic>> getArtist(String artistId) {
    _ensureConfigured();
    return _dio.get<dynamic>('/api/artists/$artistId');
  }

  void _ensureConfigured() {
    if (_apiBaseUrl.isEmpty) {
      throw StateError(
        'API_BASE_URL is not configured. Run/build with '
        '--dart-define=API_BASE_URL=https://your-api-host',
      );
    }
  }

  Future<Response<dynamic>> search(String query, String type) {
    if (_apiBaseUrl.isEmpty) {
      throw StateError(
        'API_BASE_URL is not configured. Run/build with '
        '--dart-define=API_BASE_URL=https://your-api-host',
      );
    }
    if (!const {'album', 'artist', 'track'}.contains(type)) {
      throw ArgumentError.value(type, 'type', 'Expected album, artist or track');
    }

    return _dio.get<dynamic>(
      '/api/search',
      queryParameters: {'q': query, 'type': type},
    );
  }
}
