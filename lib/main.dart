import 'dart:io';

import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:file_picker/file_picker.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  await Hive.openBox('movies');
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  ThemeMode _themeMode = ThemeMode.light;

  @override
  void initState() {
    super.initState();
    _loadTheme();
  }

  Future<void> _loadTheme() async {
    final prefs = await SharedPreferences.getInstance();
    final isDark = prefs.getBool('darkTheme') ?? false;
    setState(() {
      _themeMode = isDark ? ThemeMode.dark : ThemeMode.light;
    });
  }

  Future<void> _changeTheme(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('darkTheme', value);
    setState(() {
      _themeMode = value ? ThemeMode.dark : ThemeMode.light;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Мини Кинопоиск',
      themeMode: _themeMode,
      theme: ThemeData.light(),
      darkTheme: ThemeData.dark(),
      home: HomePage(onThemeChanged: _changeTheme),
    );
  }
}

class HomePage extends StatelessWidget {
  final Function(bool) onThemeChanged;

  const HomePage({super.key, required this.onThemeChanged});

  @override
  Widget build(BuildContext context) {
    final box = Hive.box('movies');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Любимые фильмы'),
        actions: [
          Switch(
            value: Theme.of(context).brightness == Brightness.dark,
            onChanged: onThemeChanged,
          )
        ],
      ),
      body: ValueListenableBuilder(
        valueListenable: box.listenable(),
        builder: (context, Box box, _) {
          if (box.isEmpty) {
            return const Center(child: Text('Фильмов нет'));
          }

          return ListView.builder(
            itemCount: box.length,
            itemBuilder: (context, index) {
              final movie = box.getAt(index);
              return ListTile(
                leading: movie['image'] != null
                    ? Image.file(
                        File(movie['image']),
                        width: 50,
                        fit: BoxFit.cover,
                      )
                    : const Icon(Icons.movie),
                title: Text(movie['title']),
                subtitle: Text(
                    '${movie['year']} • ${movie['genre']}'),
                trailing: IconButton(
                  icon: const Icon(Icons.delete),
                  onPressed: () => box.deleteAt(index),
                ),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => MoviePage(
                        index: index,
                        movie: movie,
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const MoviePage()),
          );
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}

class MoviePage extends StatefulWidget {
  final int? index;
  final Map? movie;

  const MoviePage({super.key, this.index, this.movie});

  @override
  State<MoviePage> createState() => _MoviePageState();
}

class _MoviePageState extends State<MoviePage> {
  final _titleController = TextEditingController();
  final _yearController = TextEditingController();
  final _genreController = TextEditingController();
  String? _imagePath;

  @override
  void initState() {
    super.initState();
    if (widget.movie != null) {
      _titleController.text = widget.movie!['title'];
      _yearController.text = widget.movie!['year'];
      _genreController.text = widget.movie!['genre'];
      _imagePath = widget.movie!['image'];
    }
  }

  Future<void> _pickImage() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.image,
    );
    if (result != null) {
      setState(() {
        _imagePath = result.files.single.path;
      });
    }
  }

  void _saveMovie() {
    final box = Hive.box('movies');

    final movie = {
      'title': _titleController.text,
      'year': _yearController.text,
      'genre': _genreController.text,
      'image': _imagePath,
    };

    if (widget.index == null) {
      box.add(movie);
    } else {
      box.putAt(widget.index!, movie);
    }

    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.index == null
            ? 'Добавить фильм'
            : 'Редактировать фильм'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: _titleController,
              decoration:
                  const InputDecoration(labelText: 'Название'),
            ),
            TextField(
              controller: _yearController,
              decoration:
                  const InputDecoration(labelText: 'Год'),
            ),
            TextField(
              controller: _genreController,
              decoration:
                  const InputDecoration(labelText: 'Жанр'),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                ElevatedButton(
                  onPressed: _pickImage,
                  child: const Text('Выбрать картинку'),
                ),
                const SizedBox(width: 10),
                if (_imagePath != null)
                  const Icon(Icons.check, color: Colors.green),
              ],
            ),
            const Spacer(),
            ElevatedButton(
              onPressed: _saveMovie,
              child: const Text('Сохранить'),
            ),
          ],
        ),
      ),
    );
  }
}