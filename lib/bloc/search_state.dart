abstract class SearchState {}

class SearchInitial extends SearchState {}

class SearchLoading extends SearchState {}

class SearchLoaded extends SearchState {
  final List<dynamic> results;
  final String type;

  SearchLoaded(this.results, this.type);
}

class SearchError extends SearchState {
  final String title;
  final String errorMessage;
  final String? details;
  final bool retryable;

  SearchError({
    required this.title,
    required this.errorMessage,
    this.details,
    this.retryable = false,
  });
}
