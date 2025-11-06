import 'dart:io';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

class AudioManager {
  AudioManager._internal() {
    _player.onDurationChanged.listen((d) => duration.value = d);
    _player.onPositionChanged.listen((p) => position.value = p);
    _player.onPlayerStateChanged.listen((s) {
      isPlaying.value = s == PlayerState.playing;
    });
    _player.onPlayerComplete.listen((_) async {
      // Small delay before transitioning to the next track for a smoother UX
      await Future.delayed(const Duration(seconds: 1));
      if (isLooping.value) {
        await _playCurrent();
      } else {
        await next();
      }
    });
  }

  static final AudioManager instance = AudioManager._internal();

  final AudioPlayer _player = AudioPlayer();

  final ValueNotifier<List<File>> queue = ValueNotifier<List<File>>([]);
  final ValueNotifier<int> currentIndex = ValueNotifier<int>(-1);
  final ValueNotifier<bool> isPlaying = ValueNotifier<bool>(false);
  final ValueNotifier<bool> isLooping = ValueNotifier<bool>(false);
  final ValueNotifier<Duration> duration = ValueNotifier<Duration>(
    Duration.zero,
  );
  final ValueNotifier<Duration> position = ValueNotifier<Duration>(
    Duration.zero,
  );

  File? get currentFile {
    final idx = currentIndex.value;
    final list = queue.value;
    if (idx >= 0 && idx < list.length) return list[idx];
    return null;
  }

  Future<void> setQueue(List<File> files, int startIndex) async {
    queue.value = List<File>.from(files);
    currentIndex.value = startIndex.clamp(0, files.length - 1);
    await _playCurrent();
  }

  Future<void> play() async {
    await _player.resume();
    isPlaying.value = true;
  }

  Future<void> pause() async {
    await _player.pause();
    isPlaying.value = false;
  }

  Future<void> seek(Duration d) async {
    await _player.seek(d);
  }

  Future<void> next() async {
    if (currentIndex.value < queue.value.length - 1) {
      currentIndex.value = currentIndex.value + 1;
      await _playCurrent();
    } else {
      // Reached end of queue; keep the current source loaded so user can seek or go previous
      isPlaying.value = false;
      // Ensure the position reflects completion
      if (duration.value > Duration.zero) {
        position.value = duration.value;
      }
    }
  }

  Future<void> previous() async {
    if (currentIndex.value > 0) {
      currentIndex.value = currentIndex.value - 1;
      await _playCurrent();
    }
  }

  Future<void> toggleLoop() async {
    isLooping.value = !isLooping.value;
  }

  Future<void> _playCurrent() async {
    final file = currentFile;
    if (file == null) return;
    await _player.stop();
    await _player.play(DeviceFileSource(file.path));
    isPlaying.value = true;
  }

  Future<void> playAt(int index) async {
    if (index < 0 || index >= queue.value.length) return;
    currentIndex.value = index;
    await _playCurrent();
  }
}
