import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;

import '../config.dart';
import '../models.dart';
import '../progress.dart';
import '../theme.dart';

class SettingsPage extends StatelessWidget {
  final Content content;
  final Progress progress;
  final Future<void> Function() onRefresh;
  const SettingsPage({
    super.key,
    required this.content,
    required this.progress,
    required this.onRefresh,
  });

  void _say(BuildContext context, String message) =>
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));

  Future<void> _refresh(BuildContext context) async {
    if (contentUrl.isEmpty) {
      _say(context, 'Add your GitHub link in lib/config.dart first.');
      return;
    }
    await onRefresh();
    if (context.mounted) _say(context, 'Lessons checked.');
  }

  Future<void> _copy(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: progress.exportJson()));
    if (context.mounted) {
      _say(context, 'Backup copied. Paste it in your notes or an email.');
    }
  }

  Future<void> _restore(BuildContext context) async {
    final clip = await Clipboard.getData(Clipboard.kTextPlain);
    if (!context.mounted) return;
    final controller = TextEditingController(text: clip?.text ?? '');
    final raw = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Restore backup'),
        content: TextField(
          controller: controller,
          maxLines: 6,
          decoration: const InputDecoration(
            hintText: 'Paste your backup here',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, controller.text),
            child: const Text('Restore'),
          ),
        ],
      ),
    );
    if (raw == null || raw.trim().isEmpty || !context.mounted) return;
    try {
      await progress.importJson(raw);
      await onRefresh();
      if (context.mounted) _say(context, 'Progress restored.');
    } catch (_) {
      if (context.mounted) {
        _say(
          context,
          'This text is not a backup from this app. Copy the whole backup and try again.',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = Palette.of(context);
    final soft = t.bodyMedium?.copyWith(color: p.soft);
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        children: [
          Text('Streak', style: t.titleLarge),
          const SizedBox(height: 4),
          Text(
            'Best streak: ${progress.bestStreak} ${progress.bestStreak == 1 ? 'day' : 'days'}. '
            '${progress.freezeAvailable ? 'Your freeze is ready: you can miss one day.' : 'You used your freeze. A new one comes 7 days after the day you missed.'}',
            style: soft,
          ),
          const SizedBox(height: 28),
          Text('Lessons', style: t.titleLarge),
          const SizedBox(height: 4),
          Text(
            'Version ${content.version}, updated ${content.updated}.',
            style: soft,
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: () => _refresh(context),
            child: const Text('Check for new lessons'),
          ),
          const SizedBox(height: 28),
          Text('Backup', style: t.titleLarge),
          const SizedBox(height: 4),
          Text(
            'Your progress is saved only on this phone. Copy a backup before you '
            'reinstall the app or change phone.',
            style: soft,
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: () => _copy(context),
            child: const Text('Copy backup'),
          ),
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: () => _restore(context),
            child: const Text('Restore backup'),
          ),
        ],
      ),
    );
  }
}
