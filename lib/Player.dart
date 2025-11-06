import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'audio_manager.dart';
import 'theme_controller.dart';

class PlayerPage extends StatefulWidget {
  final List<File> musicFiles;
  final int currentIndex;

  const PlayerPage({
    super.key,
    required this.musicFiles,
    required this.currentIndex,
  });

  @override
  State<PlayerPage> createState() => _PlayerPageState();
}

class _PlayerPageState extends State<PlayerPage> {
  final manager = AudioManager.instance;

  File get currentFile => manager.currentFile ?? widget.musicFiles[widget.currentIndex];

  @override
  void initState() {
    super.initState();
    // Avoid resetting playback when opening the full player from the mini-player
    final currentQueue = manager.queue.value;
    final sameLength = currentQueue.length == widget.musicFiles.length;
    bool sameQueue = sameLength;
    if (sameLength) {
      for (int i = 0; i < currentQueue.length; i++) {
        if (currentQueue[i].path != widget.musicFiles[i].path) {
          sameQueue = false;
          break;
        }
      }
    }
    if (!(sameQueue && manager.currentIndex.value == widget.currentIndex)) {
      manager.setQueue(widget.musicFiles, widget.currentIndex);
    }
  }

  void _playNext() { manager.next(); }
  void _playPrevious() { manager.previous(); }

  String _formatTime(Duration d) {
    final minutes = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return "$minutes:$seconds";
  }

  @override
  void dispose() { super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final fileName = p.basename(currentFile.path);

    return Scaffold(
      backgroundColor: Colors.black, // 🔹 Black background
      appBar: AppBar(
        title: ValueListenableBuilder<int>(
          valueListenable: manager.currentIndex,
          builder: (context, _, __) {
            final updatedName = p.basename(currentFile.path);
            return Text(
              updatedName,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white),
            );
          },
        ),
        backgroundColor: Theme.of(context).colorScheme.primary, // use theme color
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: ValueListenableBuilder<bool>(
        valueListenable: ThemeController.instance.doubleTapSkipEnabled,
        builder: (context, doubleTapEnabled, child) => GestureDetector(
          behavior: HitTestBehavior.opaque,
          onDoubleTapDown: doubleTapEnabled
              ? (details) {
                  final width = MediaQuery.of(context).size.width;
                  final x = details.globalPosition.dx;
                  if (x < width / 2) {
                    _playPrevious();
                  } else {
                    _playNext();
                  }
                }
              : null,
          child: child!,
        ),
        child: ValueListenableBuilder<int>(
          valueListenable: manager.currentIndex,
          builder: (context, _, __) {
            final currentName = p.basename(currentFile.path);
            return Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                Icon(Icons.album, size: 180, color: Theme.of(context).colorScheme.primary),
                const SizedBox(height: 40),
                Text(
                  currentName,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
            const SizedBox(height: 20),
            ValueListenableBuilder<Duration>(
              valueListenable: manager.position,
              builder: (context, pos, _) {
                return Slider(
                  value: pos.inSeconds.toDouble(),
                  max: manager.duration.value.inSeconds.toDouble() > 0
                      ? manager.duration.value.inSeconds.toDouble()
                  : 1.0,
                  onChanged: (value) {
                    manager.seek(Duration(seconds: value.toInt()));
                  },
                  activeColor: Theme.of(context).colorScheme.primary,
                  inactiveColor: Theme.of(context).colorScheme.primary.withOpacity(0.4),
                );
              },
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
              ValueListenableBuilder<Duration>(
                valueListenable: manager.position,
                builder: (context, pos, _) => Text(
                  _formatTime(pos),
                  style: const TextStyle(color: Colors.white70),
                ),
              ),
                ValueListenableBuilder<Duration>(
                  valueListenable: manager.duration,
                  builder: (context, dur, _) => Text(
                  _formatTime(dur),
                  style: const TextStyle(color: Colors.white70),
                )),
              ],
            ),
            const SizedBox(height: 5),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                ValueListenableBuilder<bool>(
                  valueListenable: manager.isLooping,
                  builder: (context, looping, _) => IconButton(
                    icon: Icon(
                      looping ? Icons.repeat_one : Icons.repeat,
                      size: 40,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    onPressed: () { manager.toggleLoop(); },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 2),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  icon: const Icon(
                    Icons.skip_previous,
                    size: 50,
                    color: Colors.white,
                  ),
                  onPressed: _playPrevious,
                ),
                const SizedBox(width: 30),
                ValueListenableBuilder<bool>(
                  valueListenable: manager.isPlaying,
                  builder: (context, playing, _) => IconButton(
                    icon: Icon(
                      playing ? Icons.pause_circle_filled : Icons.play_circle_fill,
                      size: 80,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    onPressed: () { playing ? manager.pause() : manager.play(); },
                  ),
                ),
                const SizedBox(width: 30),
                IconButton(
                  icon: const Icon(
                    Icons.skip_next,
                    size: 50,
                    color: Colors.white,
                  ),
                  onPressed: _playNext,
                ),
              ],
            ),
          ],
              ),
            );
          },
        ),
      ),
    );
  }
}
