import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';
import 'notify.dart';
import 'progress.dart';
import 'screens/library.dart';
import 'screens/speaking.dart';
import 'screens/today.dart';
import 'screens/topics.dart';
import 'screens/videos.dart';
import 'services.dart';
import 'theme.dart';

void main() => runApp(const SpanishApp());

class SpanishApp extends StatelessWidget {
  const SpanishApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Español',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Palette.light, Brightness.light),
      darkTheme: buildTheme(Palette.dark, Brightness.dark),
      themeMode: ThemeMode.system, // follows the phone's dark mode
      home: const Shell(),
    );
  }
}

class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  Content? content;
  Progress? progress;
  int tab = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _askThenPlan(Progress p) async {
    if (p.reminderOn) await Notify.askPermission();
    await Notify.plan(p);
  }

  void _changed() {
    setState(() {});
    final p = progress;
    if (p != null) Notify.plan(p);
  }

  Future<void> _load() async {
    if (content == null) {
      final c = await ContentRepo.local();
      final p = Progress(PrefsStore(await SharedPreferences.getInstance()));
      if (!mounted) return;
      setState(() {
        content = c;
        progress = p;
      });
      _askThenPlan(p);
    }
    final fresh = await ContentRepo.fetch();
    if (!mounted) return;
    setState(() {
      if (fresh != null && fresh.version >= content!.version) content = fresh;
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = content;
    final p = progress;
    if (c == null || p == null) {
      // Same green as the splash screen, so there is no flash.
      return const Scaffold(backgroundColor: Color(0xFF0A7546));
    }
    final pages = <Widget>[
      TodayScreen(
        content: c,
        progress: p,
        onRefresh: _load,
        onChanged: _changed,
      ),
      TopicsScreen(
        content: c,
        progress: p,
        onChanged: _changed,
      ),
      SpeakScreen(
        content: c,
        progress: p,
        onChanged: _changed,
      ),
      VideosScreen(
        content: c,
        progress: p,
        onChanged: _changed,
      ),
      ReadScreen(content: c, progress: p),
    ];
    return Scaffold(
      body: SafeArea(child: pages[tab]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.today), label: 'Today'),
          NavigationDestination(icon: Icon(Icons.grid_view), label: 'Topics'),
          NavigationDestination(icon: Icon(Icons.mic), label: 'Speak'),
          NavigationDestination(
            icon: Icon(Icons.play_circle_outline),
            label: 'Videos',
          ),
          NavigationDestination(icon: Icon(Icons.menu_book), label: 'Read'),
        ],
      ),
    );
  }
}
