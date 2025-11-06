import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'Player.dart';

class LibrariesPage extends StatefulWidget {
  const LibrariesPage({super.key});

  @override
  State<LibrariesPage> createState() => _LibrariesPageState();
}

/// Embeddable view (no Scaffold) for use inside tabs
class LibrariesView extends StatefulWidget {
  const LibrariesView({super.key});

  @override
  State<LibrariesView> createState() => _LibrariesViewState();
}

class _LibrariesViewState extends State<LibrariesView> {
  Map<String, List<String>> _libraries = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadLibraries();
  }

  Future<void> _loadLibraries() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_librariesKey());
    if (raw != null && raw.isNotEmpty) {
      final decoded = json.decode(raw) as Map<String, dynamic>;
      _libraries = decoded.map(
        (k, v) => MapEntry(k, (v as List).cast<String>()),
      );
    }
    setState(() => _loading = false);
  }

  Future<void> _saveLibraries() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(_librariesKey(), json.encode(_libraries));
  }

  Future<void> _createLibraryDialog() async {
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (context) =>
          _nameDialog(context, controller, title: 'New library'),
    );
    if (name == null || name.trim().isEmpty) return;
    final key = name.trim();
    if (_libraries.containsKey(key)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('A library with that name already exists'),
        ),
      );
      return;
    }
    setState(() => _libraries[key] = []);
    await _saveLibraries();
  }

  Future<void> _renameLibrary(String oldName) async {
    final controller = TextEditingController(text: oldName);
    final newName = await showDialog<String>(
      context: context,
      builder: (context) =>
          _nameDialog(context, controller, title: 'Rename library'),
    );
    if (newName == null) return;
    final key = newName.trim();
    if (key.isEmpty || key == oldName) return;
    if (_libraries.containsKey(key)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('A library with that name already exists'),
        ),
      );
      return;
    }
    final items = _libraries.remove(oldName) ?? [];
    setState(() => _libraries[key] = items);
    await _saveLibraries();
  }

  Future<void> _deleteLibrary(String name) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete library?'),
        content: Text(
          'This will remove "$name" and its song list (files remain on device).',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    setState(() => _libraries.remove(name));
    await _saveLibraries();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Center(
        child: CircularProgressIndicator(
          color: Theme.of(context).colorScheme.primary,
        ),
      );
    }
    if (_libraries.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'No libraries yet',
              style: TextStyle(color: Colors.white70),
            ),
            const SizedBox(height: 8),
            ElevatedButton.icon(
              onPressed: _createLibraryDialog,
              icon: const Icon(Icons.add),
              label: const Text('Create library'),
            ),
          ],
        ),
      );
    }
    return ListView(
      children: _libraries.keys.map((name) {
        final count = _libraries[name]?.length ?? 0;
        return Card(
          color: Colors.blueGrey.shade900.withOpacity(0.6),
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: ListTile(
            title: Text(
              name,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
            subtitle: Text(
              '$count songs',
              style: const TextStyle(color: Colors.white70),
            ),
            onTap: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => LibraryDetailPage(libraryName: name),
                ),
              );
              await _loadLibraries();
            },
            trailing: PopupMenuButton<String>(
              iconColor: Colors.white,
              onSelected: (value) {
                if (value == 'rename') {
                  _renameLibrary(name);
                } else if (value == 'delete') {
                  _deleteLibrary(name);
                }
              },
              itemBuilder: (context) => const [
                PopupMenuItem(value: 'rename', child: Text('Rename')),
                PopupMenuItem(value: 'delete', child: Text('Delete')),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  AlertDialog _nameDialog(
    BuildContext context,
    TextEditingController controller, {
    required String title,
  }) {
    return AlertDialog(
      title: Text(title),
      content: TextField(
        controller: controller,
        decoration: const InputDecoration(labelText: 'Library name'),
        autofocus: true,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, controller.text),
          child: const Text('Save'),
        ),
      ],
    );
  }
}

class _LibrariesPageState extends State<LibrariesPage> {
  Map<String, List<String>> _libraries = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadLibraries();
  }

  Future<void> _loadLibraries() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('libraries_v1');
    if (raw != null && raw.isNotEmpty) {
      final decoded = json.decode(raw) as Map<String, dynamic>;
      _libraries = decoded.map(
        (k, v) => MapEntry(k, (v as List).cast<String>()),
      );
    }
    setState(() => _loading = false);
  }

  Future<void> _saveLibraries() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString('libraries_v1', json.encode(_libraries));
  }

  Future<void> _createLibraryDialog() async {
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (context) =>
          _nameDialog(context, controller, title: 'New library'),
    );
    if (name == null || name.trim().isEmpty) return;
    final key = name.trim();
    if (_libraries.containsKey(key)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('A library with that name already exists'),
        ),
      );
      return;
    }
    setState(() => _libraries[key] = []);
    await _saveLibraries();
  }

  Future<void> _renameLibrary(String oldName) async {
    final controller = TextEditingController(text: oldName);
    final newName = await showDialog<String>(
      context: context,
      builder: (context) =>
          _nameDialog(context, controller, title: 'Rename library'),
    );
    if (newName == null) return;
    final key = newName.trim();
    if (key.isEmpty || key == oldName) return;
    if (_libraries.containsKey(key)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('A library with that name already exists'),
        ),
      );
      return;
    }
    final items = _libraries.remove(oldName) ?? [];
    setState(() => _libraries[key] = items);
    await _saveLibraries();
  }

  Future<void> _deleteLibrary(String name) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete library?'),
        content: Text(
          'This will remove "$name" and its song list (files remain on device).',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    setState(() => _libraries.remove(name));
    await _saveLibraries();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.primary,
        title: const Text('Libraries', style: TextStyle(color: Colors.white)),
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            onPressed: _createLibraryDialog,
            icon: const Icon(Icons.add, color: Colors.white),
            tooltip: 'Create library',
          ),
        ],
      ),
      body: _loading
          ? Center(
              child: CircularProgressIndicator(
                color: Theme.of(context).colorScheme.primary,
              ),
            )
          : _libraries.isEmpty
          ? const Center(
              child: Text(
                'No libraries yet. Tap + to create one.',
                style: TextStyle(color: Colors.white70),
              ),
            )
          : ListView(
              children: _libraries.keys.map((name) {
                final count = _libraries[name]?.length ?? 0;
                return Card(
                  color: Colors.blueGrey.shade900.withOpacity(0.6),
                  margin: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: ListTile(
                    title: Text(
                      name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      '$count songs',
                      style: const TextStyle(color: Colors.white70),
                    ),
                    onTap: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => LibraryDetailPage(libraryName: name),
                        ),
                      );
                      await _loadLibraries();
                    },
                    trailing: PopupMenuButton<String>(
                      iconColor: Colors.white,
                      onSelected: (value) {
                        if (value == 'rename') {
                          _renameLibrary(name);
                        } else if (value == 'delete') {
                          _deleteLibrary(name);
                        }
                      },
                      itemBuilder: (context) => [
                        const PopupMenuItem(
                          value: 'rename',
                          child: Text('Rename'),
                        ),
                        const PopupMenuItem(
                          value: 'delete',
                          child: Text('Delete'),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
    );
  }

  AlertDialog _nameDialog(
    BuildContext context,
    TextEditingController controller, {
    required String title,
  }) {
    return AlertDialog(
      title: Text(title),
      content: TextField(
        controller: controller,
        decoration: const InputDecoration(labelText: 'Library name'),
        autofocus: true,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, controller.text),
          child: const Text('Save'),
        ),
      ],
    );
  }
}

class LibraryDetailPage extends StatefulWidget {
  final String libraryName;
  const LibraryDetailPage({super.key, required this.libraryName});

  @override
  State<LibraryDetailPage> createState() => _LibraryDetailPageState();
}

class _LibraryDetailPageState extends State<LibraryDetailPage> {
  List<String> _paths = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final libs = await _readLibraries();
    setState(() {
      _paths = List<String>.from(libs[widget.libraryName] ?? []);
      _loading = false;
    });
  }

  Future<Map<String, List<String>>> _readLibraries() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_librariesKey());
    if (raw == null || raw.isEmpty) return {};
    final decoded = json.decode(raw) as Map<String, dynamic>;
    return decoded.map((k, v) => MapEntry(k, (v as List).cast<String>()));
  }

  Future<void> _writeLibraries(Map<String, List<String>> data) async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(_librariesKey(), json.encode(data));
  }

  Future<void> _removeAt(int index) async {
    final libs = await _readLibraries();
    final list = List<String>.from(libs[widget.libraryName] ?? []);
    if (index < 0 || index >= list.length) return;
    list.removeAt(index);
    libs[widget.libraryName] = list;
    await _writeLibraries(libs);
    setState(() => _paths = list);
  }

  Future<void> _moveToAnotherLibrary(String path) async {
    final names = await getLibraryNames();
    final others = names.where((n) => n != widget.libraryName).toList();
    String? selected = others.isNotEmpty ? others.first : null;
    final controller = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setStateDialog) {
          return AlertDialog(
            title: const Text('Move to library'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (others.isNotEmpty)
                  DropdownButtonFormField<String>(
                    value: selected,
                    items: others
                        .map(
                          (name) =>
                              DropdownMenuItem(value: name, child: Text(name)),
                        )
                        .toList(),
                    onChanged: (v) => setStateDialog(() => selected = v),
                    decoration: const InputDecoration(
                      labelText: 'Existing library',
                    ),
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
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () async {
                  final newName = controller.text.trim();
                  final target = newName.isNotEmpty ? newName : selected;
                  if (target == null || target.isEmpty) {
                    Navigator.pop(context);
                    return;
                  }
                  // ensure target exists
                  final prefs = await SharedPreferences.getInstance();
                  final raw = prefs.getString(_librariesKey());
                  Map<String, List<String>> data = {};
                  if (raw != null && raw.isNotEmpty) {
                    final decoded = json.decode(raw) as Map<String, dynamic>;
                    data = decoded.map(
                      (k, v) => MapEntry(k, (v as List).cast<String>()),
                    );
                  }
                  data.putIfAbsent(target, () => []);
                  final srcList = List<String>.from(
                    data[widget.libraryName] ?? [],
                  );
                  if (srcList.contains(path)) {
                    srcList.remove(path);
                    data[widget.libraryName] = srcList;
                  }
                  final tgtList = List<String>.from(data[target] ?? []);
                  if (!tgtList.contains(path)) {
                    tgtList.add(path);
                    data[target] = tgtList;
                  }
                  await prefs.setString(_librariesKey(), json.encode(data));
                  setState(() {
                    _paths = List<String>.from(data[widget.libraryName] ?? []);
                  });
                  if (mounted) Navigator.pop(context);
                },
                child: const Text('Move'),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.primary,
        title: Text(
          widget.libraryName,
          style: const TextStyle(color: Colors.white),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: Colors.blue))
          : _paths.isEmpty
          ? const Center(
              child: Text(
                'No songs in this library',
                style: TextStyle(color: Colors.white70),
              ),
            )
          : ListView.builder(
              itemCount: _paths.length,
              itemBuilder: (context, index) {
                final file = File(_paths[index]);
                final name = p.basename(file.path);
                return Card(
                  color: Colors.blueGrey.shade900.withOpacity(0.6),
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
                    ),
                    title: Text(
                      name,
                      style: const TextStyle(color: Colors.white),
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: PopupMenuButton<String>(
                      icon: const Icon(Icons.more_vert, color: Colors.white70),
                      onSelected: (value) async {
                        if (value == 'play') {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => PlayerPage(
                                musicFiles: _paths.map((e) => File(e)).toList(),
                                currentIndex: index,
                              ),
                            ),
                          );
                        } else if (value == 'remove') {
                          await _removeAt(index);
                        } else if (value == 'move') {
                          await _moveToAnotherLibrary(_paths[index]);
                        }
                      },
                      itemBuilder: (context) => const [
                        PopupMenuItem(value: 'play', child: Text('Play')),
                        PopupMenuItem(
                          value: 'remove',
                          child: Text('Remove from library'),
                        ),
                        PopupMenuItem(value: 'move', child: Text('Move to...')),
                      ],
                    ),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => PlayerPage(
                            musicFiles: _paths.map((e) => File(e)).toList(),
                            currentIndex: index,
                          ),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
    );
  }
}

String _librariesKey() {
  final uid = FirebaseAuth.instance.currentUser?.uid ?? 'guest';
  return 'libraries_v1_' + uid;
}

Future<List<String>> getLibraryNames() async {
  SharedPreferences prefs = await SharedPreferences.getInstance();
  final raw = prefs.getString(_librariesKey());
  if (raw == null || raw.isEmpty) return [];
  final decoded = json.decode(raw) as Map<String, dynamic>;
  return decoded.keys.toList();
}

Future<void> addSongToLibrary(String libraryName, String songPath) async {
  SharedPreferences prefs = await SharedPreferences.getInstance();
  final raw = prefs.getString(_librariesKey());
  Map<String, List<String>> libs = {};
  if (raw != null && raw.isNotEmpty) {
    final decoded = json.decode(raw) as Map<String, dynamic>;
    libs = decoded.map((k, v) => MapEntry(k, (v as List).cast<String>()));
  }
  final list = List<String>.from(libs[libraryName] ?? []);
  if (!list.contains(songPath)) {
    list.add(songPath);
    libs[libraryName] = list;
    await prefs.setString(_librariesKey(), json.encode(libs));
  }
}
