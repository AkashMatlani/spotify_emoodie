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
        return; // Prevent unnecessary API calls
      }
      _lastQuery = event.query;
      _lastType = event.type;

      emit(SearchLoading());
      try {
        final response = await apiService.search(event.query, event.type);
        emit(SearchLoaded(
            response.data['${event.type}s']['items'] ?? [], event.type));
      } catch (e) {
        // Let the same search be retried after a temporary failure.
        _lastQuery = '';
        _lastType = '';
        if (kDebugMode) {
          debugPrint("Search API Error: $e");
        }

        if (e is DioException && e.response?.statusCode == 403) {
          emit(SearchError(
            'Spotify is currently restricting catalogue search for this developer app (403). '
            'You can still use the mood playlists and featured Spotify players while API access is unavailable.',
          ));
        } else if (e is DioException && e.response == null) {
          emit(SearchError(
            'Could not reach Emoodie’s music service. Check your connection and try again.',
          ));
        } else {
          emit(SearchError(
            'We couldn’t load these results just now. Please try again in a moment.',
          ));
        }
      }
    });
  }
}
