import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';

import '../models.dart';
import '../progress.dart';
import '../services.dart';
import '../theme.dart';
import '../widgets.dart';
import 'library.dart';

/// Real voices: a short list of good videos, easiest first.
class VideosScreen extends StatelessWidget {
  final Content content;
  final Progress progress;
  final VoidCallback onChanged;
  const VideosScreen({
    super.key,
    required this.content,
    required this.progress,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = Palette.of(context);
    final levels = <String>[];
    for (final v in content.videos) {
      if (!levels.contains(v.level)) levels.add(v.level);
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      children: [
        Text('Videos', style: t.displaySmall),
        const SizedBox(height: 4),
        Text(
          'Watch, answer questions, learn one rule. You need internet.',
          style: t.bodyMedium?.copyWith(color: p.soft),
        ),
        for (final level in levels) ...[
          const SizedBox(height: 24),
          Text(level, style: t.titleLarge),
          const SizedBox(height: 10),
          for (final v in content.videos.where((v) => v.level == level)) ...[
            _VideoTile(
              video: v,
              watched: progress.videoDone(v),
              onTap: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => VideoPage(video: v, progress: progress),
                  ),
                );
                onChanged();
              },
            ),
            const SizedBox(height: 10),
          ],
        ],
      ],
    );
  }
}

class _VideoTile extends StatelessWidget {
  final Video video;
  final bool watched;
  final VoidCallback onTap;
  const _VideoTile({
    required this.video,
    required this.watched,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = Palette.of(context);
    final radius = BorderRadius.circular(18);
    return Material(
      color: p.panel,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.network(
                  'https://i.ytimg.com/vi/${video.id}/mqdefault.jpg',
                  width: 124,
                  height: 70,
                  fit: BoxFit.cover,
                  excludeFromSemantics: true,
                  errorBuilder: (context, error, stack) => Container(
                    width: 124,
                    height: 70,
                    color: p.rule,
                    child: Icon(Icons.play_arrow, color: p.soft),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      video.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: t.titleMedium?.copyWith(fontSize: 16),
                    ),
                    Text(
                      '${video.channel}, ${video.minutes} min',
                      style: t.bodyMedium?.copyWith(
                        color: p.soft,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
              if (watched) Icon(Icons.check_circle, color: p.accent),
            ],
          ),
        ),
      ),
    );
  }
}

class VideoPage extends StatefulWidget {
  final Video video;
  final Progress progress;
  const VideoPage({super.key, required this.video, required this.progress});

  @override
  State<VideoPage> createState() => _VideoPageState();
}

class _VideoPageState extends State<VideoPage> {
  late final YoutubePlayerController player;

  @override
  void initState() {
    super.initState();
    player = YoutubePlayerController.fromVideoId(
      videoId: widget.video.id,
      params: const YoutubePlayerParams(
        captionLanguage: 'es',
        showFullscreenButton: true,
        strictRelatedVideos: true,
      ),
    );
  }

  @override
  void dispose() {
    Speaker.stop();
    player.close();
    super.dispose();
  }

  Future<void> _playFrom(int second) async {
    await Speaker.stop();
    await player.seekTo(seconds: second.toDouble(), allowSeekAhead: true);
    await player.playVideo();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = Palette.of(context);
    final v = widget.video;
    final rule = v.rule;
    return Scaffold(
      appBar: AppBar(
        actions: [
          TextButton(
            onPressed: () => launchUrl(
              Uri.parse('https://www.youtube.com/watch?v=${v.id}'),
              mode: LaunchMode.externalApplication,
            ),
            child: const Text('Open in YouTube'),
          ),
          const SizedBox(width: 12),
        ],
      ),
      // The video stays in place while you scroll the questions.
      body: Column(
        children: [
          YoutubePlayer(controller: player),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
              children: [
                Text(v.title, style: t.headlineSmall),
                const SizedBox(height: 4),
                Text(
                  '${v.level}. By ${v.channel}, ${v.minutes} min',
                  style: t.bodyMedium?.copyWith(color: p.soft),
                ),
                const SizedBox(height: 12),
                Text(v.about, style: t.bodyLarge),
                const SizedBox(height: 24),
                Text('Words to know first', style: t.titleLarge),
                for (final w in v.words.entries)
                  Row(
                    children: [
                      Expanded(child: Text(w.key, style: t.titleMedium)),
                      Expanded(child: Text(w.value, style: t.bodyLarge)),
                      SpeakButton(text: w.key),
                    ],
                  ),
                const SizedBox(height: 28),
                Divider(height: 1, color: p.rule),
                const SizedBox(height: 24),
                Text('What did you understand?', style: t.titleLarge),
                const SizedBox(height: 14),
                QuizView(
                  items: v.questions,
                  onReplay: _playFrom,
                  onDone: () => widget.progress.finishVideo(v),
                ),
                if (rule != null) ...[
                  const SizedBox(height: 32),
                  Divider(height: 1, color: p.rule),
                  const SizedBox(height: 24),
                  Text('Grammar from this video', style: t.titleLarge),
                  const SizedBox(height: 14),
                  RuleView(rule: rule),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
