import 'package:audioplayers/audioplayers.dart' as audio;
import 'package:flutter_bloc/flutter_bloc.dart';

enum PlayerStatus { stopped, playing, paused, completed }

class PlayerState {
  const PlayerState({
    this.queue = const [],
    this.currentIndex = 0,
    this.status = PlayerStatus.stopped,
    this.position = Duration.zero,
    this.duration = Duration.zero,
    this.loading = false,
    this.error,
  });

  final List<Map<String, dynamic>> queue;
  final int currentIndex;
  final PlayerStatus status;
  final Duration position;
  final Duration duration;
  final bool loading;
  final String? error;

  Map<String, dynamic>? get currentTrack =>
      queue.isEmpty ? null : queue[currentIndex];

  PlayerState copyWith({
    List<Map<String, dynamic>>? queue,
    int? currentIndex,
    PlayerStatus? status,
    Duration? position,
    Duration? duration,
    bool? loading,
    String? error,
    bool clearError = false,
  }) => PlayerState(
    queue: queue ?? this.queue,
    currentIndex: currentIndex ?? this.currentIndex,
    status: status ?? this.status,
    position: position ?? this.position,
    duration: duration ?? this.duration,
    loading: loading ?? this.loading,
    error: clearError ? null : (error ?? this.error),
  );
}

class PlayerCubit extends Cubit<PlayerState> {
  PlayerCubit() : super(const PlayerState()) {
    _player.onPlayerStateChanged.listen((value) {
      final status = switch (value) {
        audio.PlayerState.playing => PlayerStatus.playing,
        audio.PlayerState.paused => PlayerStatus.paused,
        audio.PlayerState.completed => PlayerStatus.completed,
        _ => PlayerStatus.stopped,
      };
      emit(state.copyWith(status: status));
    });
    _player.onPositionChanged.listen((value) {
      emit(state.copyWith(position: value));
    });
    _player.onDurationChanged.listen((value) {
      emit(state.copyWith(duration: value));
    });
    _player.onPlayerComplete.listen((_) {
      if (state.currentIndex < state.queue.length - 1) {
        playTrackAt(state.currentIndex + 1);
      }
    });
  }

  final audio.AudioPlayer _player = audio.AudioPlayer();

  String? get previewUrl =>
      state.currentTrack?['preview_url'] as String?;

  void selectQueue(List<Map<String, dynamic>> queue, {int initialIndex = 0}) {
    if (queue.isEmpty) return;
    final index = initialIndex.clamp(0, queue.length - 1).toInt();
    emit(PlayerState(queue: List.unmodifiable(queue), currentIndex: index));
    final url = previewUrl;
    if (url != null && url.isNotEmpty) playTrackAt(index);
  }

  Future<void> playTrackAt(int index) async {
    if (index < 0 || index >= state.queue.length) return;
    emit(state.copyWith(
      currentIndex: index,
      position: Duration.zero,
      duration: Duration.zero,
      loading: true,
      clearError: true,
    ));
    try {
      await _player.stop();
      final url = previewUrl;
      if (url != null && url.isNotEmpty) {
        await _player.play(audio.UrlSource(url));
      }
    } catch (_) {
      emit(state.copyWith(error: 'Preview could not be played.'));
    } finally {
      emit(state.copyWith(loading: false));
    }
  }

  Future<void> togglePlayback() async {
    final url = previewUrl;
    if (url == null || url.isEmpty) return;
    emit(state.copyWith(loading: true, clearError: true));
    try {
      if (state.status == PlayerStatus.playing) {
        await _player.pause();
      } else if (state.status == PlayerStatus.paused) {
        await _player.resume();
      } else {
        await _player.play(audio.UrlSource(url));
      }
    } catch (_) {
      emit(state.copyWith(error: 'Preview could not be played.'));
    } finally {
      emit(state.copyWith(loading: false));
    }
  }

  Future<void> seek(Duration position) => _player.seek(position);

  @override
  Future<void> close() async {
    await _player.dispose();
    return super.close();
  }
}
