import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:file_picker/file_picker.dart';
import 'Player.dart';
import 'LibrariesPage.dart';
import 'SettingsPage.dart';
import 'package:url_launcher/url_launcher.dart';
import 'audio_manager.dart';

class MusicListPage extends StatefulWidget {
  const MusicListPage({super.key});

  @override
  State<MusicListPage> createState() => _MusicListPageState();
}

class _MusicListPageState extends State<MusicListPage> {
  int _currentTab = 0; // 0 = Playlist, 1 = Libraries, 2 = Favorites
  List<String> _musicPaths = [];
  final bool _isLoading = false;
  Set<String> _favorites = {};
  List<String> _queue = [];
  bool _hideMini = false;
  int _lastMiniIndex = -1;

  @override
  void initState() {
    super.initState();
    _loadSavedPlaylist();
    _loadFavorites();
    _loadQueue();
  }

  // Load saved playlist
  Future<void> _loadSavedPlaylist() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    List<String>? savedPaths = prefs.getStringList('playlist');
    if (savedPaths != null) {
      setState(() {
        _musicPaths = savedPaths;
      });
    }
  }

  // Save playlist
  Future<void> _savePlaylist() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('playlist', _musicPaths);
  }

  Future<void> _loadFavorites() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    final fav = prefs.getStringList(_favoritesKey()) ?? [];
    setState(() => _favorites = fav.toSet());
  }

  Future<void> _toggleFavorite(String path) async {
    setState(() {
      if (_favorites.contains(path)) {
        _favorites.remove(path);
      } else {
        _favorites.add(path);
      }
    });
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_favoritesKey(), _favorites.toList());
  }

  Future<void> _loadQueue() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    final q = prefs.getStringList('queue_v1') ?? [];
    setState(() => _queue = q);
  }

  Future<void> _saveQueue() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('queue_v1', _queue);
  }

  Future<void> _addToQueue(String path) async {
    setState(() => _queue.add(path));
    await _saveQueue();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Added to queue')),
      );
    }
  }

  Future<void> _clearQueue() async {
    setState(() => _queue.clear());
    await _saveQueue();
  }

  Future<void> _removeFromQueueAt(int index) async {
    if (index < 0 || index >= _queue.length) return;
    setState(() => _queue.removeAt(index));
    await _saveQueue();
  }

  void _openQueueSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.grey.shade900,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        final manager = AudioManager.instance;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(12.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.queue_music, color: Colors.white70),
                    const SizedBox(width: 8),
                    Text('Queue (${_queue.length})', style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
                    const Spacer(),
                    TextButton(
                      onPressed: () { manager.next(); },
                      child: const Text('Next', style: TextStyle(color: Colors.white70)),
                    ),
                    TextButton(
                      onPressed: _queue.isEmpty
                          ? null
                          : () {
                              Navigator.pop(context);
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => PlayerPage(
                                    musicFiles: _queue.map((e) => File(e)).toList(),
                                    currentIndex: 0,
                                  ),
                                ),
                              );
                            },
                      child: const Text('Play', style: TextStyle(color: Colors.blueAccent)),
                    ),
                    TextButton(
                      onPressed: _queue.isEmpty ? null : () => _clearQueue(),
                      child: const Text('Clear', style: TextStyle(color: Colors.redAccent)),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (_queue.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(8.0),
                    child: Text('Queue is empty', style: TextStyle(color: Colors.white70)),
                  )
                else
                  Flexible(
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: _queue.length,
                      itemBuilder: (context, index) {
                        final path = _queue[index];
                        final name = p.basename(path);
                        return ListTile(
                          dense: true,
                          leading: const Icon(Icons.music_note, color: Colors.white54),
                          title: Text(name, style: const TextStyle(color: Colors.white), overflow: TextOverflow.ellipsis),
                          trailing: IconButton(
                            icon: const Icon(Icons.close, color: Colors.white54),
                            onPressed: () => _removeFromQueueAt(index),
                          ),
                          onTap: () async {
                            final files = _queue.map((e) => File(e)).toList();
                            await AudioManager.instance.setQueue(files, index);
                            if (context.mounted) Navigator.pop(context);
                          },
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  // Pick multiple MP3 files
  Future<void> pickMusicFiles() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['mp3'],
      allowMultiple: true,
    );

    if (result != null) {
      setState(() {
        for (var path in result.paths.whereType<String>()) {
          if (!_musicPaths.contains(path)) {
            _musicPaths.add(path);
          }
        }
      });
      await _savePlaylist();
    }
  }

  @override
  Widget build(BuildContext context) {
    final manager = AudioManager.instance;
    return Scaffold(
      backgroundColor: Colors.black, // 🔹 Black background
      appBar: AppBar(
        title: Text(
          _currentTab == 0 ? "MP3 Player" : _currentTab == 1 ? "Libraries" : "Favorites",
          style: const TextStyle(color: Colors.white),
        ),
        backgroundColor: Theme.of(context).colorScheme.primary, // use theme color
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          // Removed open-in-new to avoid layering LibrariesPage over Libraries tab
          if (_currentTab != 1)
            IconButton(
              onPressed: _openQueueSheet,
              icon: const Icon(Icons.queue_music),
              tooltip: 'Open queue',
            ),
        ],
      ),

      // 🔹 Drawer styled to match dark theme
      drawer: Drawer(
        backgroundColor: Colors.black,
        child: ListView(
          children: [
            Container(
              height: 100,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Theme.of(context).colorScheme.primary, Colors.black],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              alignment: Alignment.bottomLeft,
              padding: const EdgeInsets.all(16),
              child: const Text(
                "Menu",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.folder, color: Colors.blueAccent),
              title: const Text(
                "Device Files",
                style: TextStyle(color: Colors.white),
              ),
              onTap: () {
                Navigator.pop(context);
                pickMusicFiles();
              },
            ),
            ListTile(
              leading: Icon(Icons.download, color: Theme.of(context).colorScheme.primary),
              title: const Text(
                "Download Songs",
                style: TextStyle(color: Colors.white),
              ),
              onTap: () async {
                Navigator.pop(context);
                final url = Uri.parse('https://ytmp3.as/AOPR/');
                if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Could not open link')),
                    );
                  }
                }
              },
            ),
            ListTile(
              leading: Icon(Icons.settings, color: Theme.of(context).colorScheme.primary),
              title: const Text(
                "Settings",
                style: TextStyle(color: Colors.white),
              ),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const SettingsPage()),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.logout, color: Colors.redAccent),
              title: const Text(
                "Sign out",
                style: TextStyle(color: Colors.white),
              ),
              onTap: () async {
                Navigator.pop(context);
                await FirebaseAuth.instance.signOut();
              },
            ),
          ],
        ),
      ),

      body: _currentTab == 0
          ? (_isLoading
              ? const Center(child: CircularProgressIndicator(color: Colors.blue))
              : (_musicPaths.isEmpty
                  ? const Center(
                      child: Text(
                        "No music found.\nMenu → Device Files",
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white70, fontSize: 16),
                      ),
                    )
                  : ListView.builder(
                      itemCount: _musicPaths.length,
                      itemBuilder: (context, index) {
                        final file = File(_musicPaths[index]);
                        final fileName = p.basename(file.path);
                        final isFav = _favorites.contains(file.path);

                        return Card(
                          color: Colors.blueGrey.shade900.withOpacity(0.6),
                          elevation: 2,
                          margin: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: ListTile(
                            leading: Icon(
                              Icons.music_note,
                              color: Theme.of(context).colorScheme.primary,
                              size: 30,
                            ),
                            title: Text(
                              fileName,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w500,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: Icon(
                                    isFav ? Icons.favorite : Icons.favorite_border,
                                    color: isFav ? Colors.redAccent : Colors.white70,
                                  ),
                                  onPressed: () => _toggleFavorite(file.path),
                                  tooltip: isFav ? 'Unfavorite' : 'Favorite',
                                ),
                                PopupMenuButton<String>(
                                  icon: const Icon(Icons.more_vert, color: Colors.white70),
                                  onSelected: (value) async {
                                    if (value == 'play') {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => PlayerPage(
                                            musicFiles: _musicPaths
                                                .map((path) => File(path))
                                                .toList(),
                                            currentIndex: index,
                                          ),
                                        ),
                                      );
                                    } else if (value == 'add_library') {
                                      await _promptAddToLibrary(_musicPaths[index]);
                                    } else if (value == 'add_queue') {
                                      await _addToQueue(_musicPaths[index]);
                                    } else if (value == 'remove_playlist') {
                                      setState(() {
                                        _musicPaths.removeAt(index);
                                      });
                                      await _savePlaylist();
                                    }
                                  },
                                  itemBuilder: (context) => const [
                                    PopupMenuItem(value: 'play', child: Text('Play')),
                                    PopupMenuItem(value: 'add_library', child: Text('Add to library')),
                                    PopupMenuItem(value: 'add_queue', child: Text('Add to queue')),
                                    PopupMenuItem(value: 'remove_playlist', child: Text('Remove from playlist')),
                                  ],
                                ),
                              ],
                            ),
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => PlayerPage(
                                    musicFiles: _musicPaths
                                        .map((path) => File(path))
                                        .toList(),
                                    currentIndex: index,
                                  ),
                                ),
                              );
                            },
                          ),
                        );
                      },
                    )))
          : _currentTab == 1
              ? const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: LibrariesView(),
                )
              : (_favorites.isEmpty
                  ? const Center(
                      child: Text('No favorites yet', style: TextStyle(color: Colors.white70)),
                    )
                  : ListView.builder(
                      itemCount: _musicPaths.where((p) => _favorites.contains(p)).length,
                      itemBuilder: (context, idx) {
                        final favList = _musicPaths.where((p) => _favorites.contains(p)).toList();
                        final path = favList[idx];
                        final file = File(path);
                        final fileName = p.basename(file.path);
                        final isFav = true;
                        return Card(
                          color: Colors.blueGrey.shade900.withOpacity(0.6),
                          elevation: 2,
                          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          child: ListTile(
                            leading: const Icon(Icons.play_arrow, color: Colors.white70),
                            title: Text(fileName, style: const TextStyle(color: Colors.white), overflow: TextOverflow.ellipsis),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: Icon(
                                    isFav ? Icons.favorite : Icons.favorite_border,
                                    color: isFav ? Colors.redAccent : Colors.white70,
                                  ),
                                  onPressed: () => _toggleFavorite(path),
                                  tooltip: 'Unfavorite',
                                ),
                                PopupMenuButton<String>(
                                  icon: const Icon(Icons.more_vert, color: Colors.white70),
                                  onSelected: (value) async {
                                    if (value == 'play') {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => PlayerPage(
                                            musicFiles: favList.map((e) => File(e)).toList(),
                                            currentIndex: idx,
                                          ),
                                        ),
                                      );
                                    } else if (value == 'add_library') {
                                      await _promptAddToLibrary(path);
                                    } else if (value == 'add_queue') {
                                      await _addToQueue(path);
                                    } else if (value == 'remove_playlist') {
                                      final removeIndex = _musicPaths.indexOf(path);
                                      if (removeIndex != -1) {
                                        setState(() {
                                          _musicPaths.removeAt(removeIndex);
                                        });
                                        await _savePlaylist();
                                      }
                                    }
                                  },
                                  itemBuilder: (context) => const [
                                    PopupMenuItem(value: 'play', child: Text('Play')),
                                    PopupMenuItem(value: 'add_library', child: Text('Add to library')),
                                    PopupMenuItem(value: 'add_queue', child: Text('Add to queue')),
                                    PopupMenuItem(value: 'remove_playlist', child: Text('Remove from playlist')),
                                  ],
                                ),
                              ],
                            ),
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => PlayerPage(
                                    musicFiles: favList.map((e) => File(e)).toList(),
                                    currentIndex: idx,
                                  ),
                                ),
                              );
                            },
                          ),
                        );
                      },
                    )),

      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentTab,
        backgroundColor: Colors.blueGrey.shade900,
        selectedItemColor: Theme.of(context).colorScheme.primary,
        unselectedItemColor: Colors.white70,
        onTap: (i) => setState(() => _currentTab = i),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.queue_music), label: 'Playlist'),
          BottomNavigationBarItem(icon: Icon(Icons.library_music), label: 'Libraries'),
          BottomNavigationBarItem(icon: Icon(Icons.favorite), label: 'Favorites'),
        ],
      ),
      bottomSheet: ValueListenableBuilder<int>(
        valueListenable: manager.currentIndex,
        builder: (context, idx, _) {
          if (_lastMiniIndex != idx) {
            _lastMiniIndex = idx;
            if (_hideMini && mounted) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                setState(() { _hideMini = false; });
              });
            }
          }
          if (_hideMini && manager.isPlaying.value && mounted) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              setState(() { _hideMini = false; });
            });
          }
          final file = manager.currentFile;
          if (_hideMini || idx < 0 || file == null) return const SizedBox.shrink();
          final name = p.basename(file.path);
          return GestureDetector(
            onTap: () {
              final q = manager.queue.value;
              final ci = manager.currentIndex.value;
              if (q.isNotEmpty && ci >= 0) {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => PlayerPage(
                      musicFiles: q,
                      currentIndex: ci,
                    ),
                  ),
                );
              }
            },
            onVerticalDragEnd: (details) {
              final v = details.primaryVelocity ?? 0;
              if (v < -150) {
                final q = manager.queue.value;
                final ci = manager.currentIndex.value;
                if (q.isNotEmpty && ci >= 0) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => PlayerPage(
                        musicFiles: q,
                        currentIndex: ci,
                      ),
                    ),
                  );
                }
              }
            },
            onHorizontalDragEnd: (details) {
              if ((details.primaryVelocity ?? 0).abs() > 200) {
                setState(() { _hideMini = true; });
              }
            },
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.black, Colors.blueGrey.shade900],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                border: const Border(top: BorderSide(color: Colors.white10)),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  Icon(Icons.music_note, color: Theme.of(context).colorScheme.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                  ValueListenableBuilder<bool>(
                    valueListenable: manager.isPlaying,
                    builder: (context, playing, __) => IconButton(
                      icon: Icon(
                        playing ? Icons.pause : Icons.play_arrow,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      onPressed: () => playing ? manager.pause() : manager.play(),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.skip_next, color: Colors.white70),
                    onPressed: manager.next,
                  ),
                  const SizedBox(width: 4),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  String _favoritesKey() {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? 'guest';
    return 'favorites_v1_' + uid;
  }

  Future<void> _promptAddToLibrary(String path) async {
    final libs = await getLibraryNames();
    String? selected = libs.isNotEmpty ? libs.first : null;
    final controller = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setStateDialog) {
          return AlertDialog(
            title: const Text('Add to library'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (libs.isNotEmpty)
                  DropdownButtonFormField<String>(
                    value: selected,
                    items: libs
                        .map((name) => DropdownMenuItem(
                              value: name,
                              child: Text(name),
                            ))
                        .toList(),
                    onChanged: (v) => setStateDialog(() => selected = v),
                    decoration: const InputDecoration(labelText: 'Existing library'),
                  ),
                const SizedBox(height: 12),
                TextField(
                  controller: controller,
                  decoration: const InputDecoration(
                    labelText: 'Or create new library',
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
              TextButton(
                onPressed: () async {
                  final newName = controller.text.trim();
                  final chosen = newName.isNotEmpty ? newName : selected;
                  if (chosen == null || chosen.isEmpty) {
                    Navigator.pop(context);
                    return;
                  }
                  final names = await getLibraryNames();
                  if (!names.contains(chosen)) {
                    final prefs = await SharedPreferences.getInstance();
                    final raw = prefs.getString('libraries_v1');
                    Map<String, List<String>> data = {};
                    if (raw != null && raw.isNotEmpty) {
                      final decoded = json.decode(raw) as Map<String, dynamic>;
                      data = decoded.map((k, v) => MapEntry(k, (v as List).cast<String>()));
                    }
                    data[chosen] = [];
                    await prefs.setString('libraries_v1', json.encode(data));
                  }
                  await addSongToLibrary(chosen, path);
                  if (mounted) {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Added to "$chosen"')),
                    );
                  }
                },
                child: const Text('Add'),
              ),
            ],
          );
        },
      ),
    );
  }
}
