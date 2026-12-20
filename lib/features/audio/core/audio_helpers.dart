import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/services/file_service.dart';

Future<File> saveAudioOutput(
  Uint8List bytes,
  String prefix, {
  String extension = 'mp3',
}) async {
  final directory = await getApplicationDocumentsDirectory();
  final file = File(
    '${directory.path}/${prefix}_${DateTime.now().millisecondsSinceEpoch}.$extension',
  );
  await file.writeAsBytes(bytes);
  return file;
}

String formatByteSize(int bytes) {
  if (bytes < 1024) return '$bytes B';
  final kb = bytes / 1024;
  if (kb < 1024) return '${kb.toStringAsFixed(1)} KB';
  final mb = kb / 1024;
  if (mb < 1024) return '${mb.toStringAsFixed(2)} MB';
  return '${(mb / 1024).toStringAsFixed(2)} GB';
}

class AudioOutputCard extends StatelessWidget {
  const AudioOutputCard({super.key, required this.title, required this.file});

  final String title;
  final File file;

  Future<int> _fileSize() async {
    try {
      return await file.length();
    } catch (_) {
      return 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final name = file.path.split(RegExp(r'[\\/]')).last;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(name),
            FutureBuilder<int>(
              future: _fileSize(),
              builder: (context, snapshot) => Text(
                formatByteSize(snapshot.data ?? 0),
                style: theme.textTheme.bodySmall,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.tonalIcon(
                  onPressed: () => FileService.share(file),
                  icon: const Icon(Icons.share_outlined),
                  label: const Text('Share'),
                ),
                FilledButton.tonalIcon(
                  onPressed: () => FileService.open(file),
                  icon: const Icon(Icons.open_in_new),
                  label: const Text('Open'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
