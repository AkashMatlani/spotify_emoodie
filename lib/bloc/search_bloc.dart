import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:spotify_emoodie/repository/spotify_repository.dart';
import 'package:spotify_emoodie/bloc/search_events.dart';
import 'package:spotify_emoodie/bloc/search_state.dart';

class SearchBloc extends Bloc<SearchEvent, SearchState> {
  final SpotifyRepository apiService = SpotifyRepository();
  String _lastQuery = '';
  String _lastType = '';

  SearchBloc() : super(SearchInitial()) {
    on<FetchSearchResults>((event, emit) async {
      if (event.query == _lastQuery && event.type == _lastType) {
        return;
      }
      _lastQuery = event.query;
      _lastType = event.type;

      emit(SearchLoading());
      try {
        final response = await apiService.search(event.query, event.type);
        final data = response.data;
        final items = data is Map
            ? (data['${event.type}s'] is Map
                ? (data['${event.type}s'] as Map)['items']
                : null)
            : null;
        emit(SearchLoaded(items is List ? items : <dynamic>[], event.type));
      } catch (error, stackTrace) {
        // Clear the de-duplication guard so a failed search can be retried.
        _lastQuery = '';
        _lastType = '';
        if (kDebugMode) {
          if (error is DioException) {
            final status = error.response?.statusCode;
            // Spotify's current 403 developer-access restriction is an expected
            // handled state, not an app crash. Keep console output concise.
            if (status == 403) {
              debugPrint(
                'Music search unavailable: Spotify developer access is restricted (HTTP 403).',
              );
            } else {
              debugPrint(
                'Search request failed'
                '${status == null ? '' : ' (HTTP $status)'}: '
                '${error.message ?? error.type.name}',
              );
            }
          } else {
            debugPrint('Search request failed: ${error.runtimeType}');
          }
        }
        emit(_friendlyError(error));
      }
    });
  }

  SearchError _friendlyError(Object error) {
    if (error is DioException) {
      final status = error.response?.statusCode;

      if (status == 403) {
        return SearchError(
          title: 'Music search is unavailable',
          errorMessage:
              'Our music catalogue search is currently restricted for this app. '
              'You can still enjoy featured music and explore all of your mood playlists.',
          details: 'This does not affect your Emoodie account or Spotify sign-in.',
        );
      }
      if (status == 401) {
        return SearchError(
          title: 'We couldn’t authorise this search',
          errorMessage:
              'The music service needs attention before it can return search results. '
              'Please try again later.',
          details: 'Your Emoodie account is still available.',
        );
      }
      if (status == 429) {
        return SearchError(
          title: 'A little pause before the next search',
          errorMessage:
              'We’ve received too many search requests in a short time. '
              'Please wait a moment, then try again.',
          retryable: true,
        );
      }
      if (status != null && status >= 500) {
        return SearchError(
          title: 'Music search is taking a break',
          errorMessage:
              'The music service is temporarily unavailable. Your mood playlists '
              'and featured music are still here.',
          retryable: true,
        );
      }
      if (status == null ||
          error.type == DioExceptionType.connectionError ||
          error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.receiveTimeout ||
          error.type == DioExceptionType.sendTimeout) {
        return SearchError(
          title: 'You seem to be offline',
          errorMessage:
              'We couldn’t connect to the music service. Check your internet '
              'connection and try again.',
          retryable: true,
        );
      }
    }

    if (error is StateError || error is ArgumentError) {
      return SearchError(
        title: 'Search isn’t ready yet',
        errorMessage:
            'The music service hasn’t been configured for this app. '
            'Please try again later.',
      );
    }

    return SearchError(
      title: 'We couldn’t load those results',
      errorMessage:
          'Something unexpected happened while searching. Please try again in a moment.',
      retryable: true,
    );
  }
}
