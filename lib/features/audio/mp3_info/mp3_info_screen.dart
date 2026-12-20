import 'dart:io';

import 'package:flutter/material.dart';

import '../../../core/services/file_service.dart';
import '../../../core/widgets/shared_widgets.dart';
import '../core/audio_helpers.dart';
import '../core/tools/mp3_tools.dart';

class Mp3InfoScreen extends StatefulWidget {
  const Mp3InfoScreen({super.key});

  @override
  State<Mp3InfoScreen> createState() => _Mp3InfoScreenState();
}

class _Mp3InfoScreenState extends State<Mp3InfoScreen> {
  File? _selectedFile;
  Mp3AudioInfo? _info;
  bool _isLoading = false;
  String _error = '';

  Future<void> _pickFile() async {
    final file = await FileService.pickAudio();
    if (file == null) return;
    setState(() {
      _selectedFile = file;
      _info = null;
      _isLoading = true;
      _error = '';
    });
    try {
      final info = inspectMp3(await file.readAsBytes());
      if (!mounted) return;
      setState(() => _info = info);
    } on FormatException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (error) {
      if (mounted) setState(() => _error = 'Error: $error');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String _fileName(File file) => file.path.split(RegExp(r'[\\/]')).last;

  String _report(File file, Mp3AudioInfo info) {
    final lines = <String>[
      'File: ${_fileName(file)}',
      'Size: ${formatByteSize(info.fileSizeBytes)} (${info.fileSizeBytes} bytes)',
      'Duration: ${info.durationLabel}',
      'Frames: ${info.frameCount}',
      'Average bitrate: ${info.averageBitrateKbps} kbps',
      info.isVbr
          ? 'Bitrate mode: Variable (VBR)'
          : 'Bitrate mode: Constant ${info.constantBitrateKbps} kbps',
      'Sample rate: ${info.sampleRate} Hz',
      'Channels: ${info.channels == 1 ? 'Mono' : 'Stereo'}',
      'MPEG version: ${info.version.label}',
      'VBR header: ${info.hasVbrHeader ? 'Present' : 'None'}',
      'ID3v2 tag: ${info.hasId3v2 ? '${info.id3v2Size} bytes' : 'None'}',
      'ID3v1 tag: ${info.hasId3v1 ? 'Present' : 'None'}',
    ];
    return lines.join('\n');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final info = _info;
    final file = _selectedFile;
    final report = info != null && file != null ? _report(file, info) : '';
    return Scaffold(
      appBar: AppBar(
        title: const Text('MP3 Info Viewer'),
        actions: [
          if (report.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: CopyButton(text: report, label: 'Report'),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Inspect MP3 metadata, frame counts, bitrate mode, and tags '
            'without playing or re-encoding the file.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _isLoading ? null : _pickFile,
            icon: _isLoading
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.audio_file_outlined),
            label: Text(file == null ? 'Pick MP3' : 'Change MP3'),
          ),
          const SizedBox(height: 16),
          if (_error.isNotEmpty)
            Text(
              _error,
              style: theme.textTheme.bodySmall?.copyWith(color: Colors.red),
            ),
          if (info != null && file != null) ...[
            Text('Audio details', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    _InfoRow(label: 'File', value: _fileName(file)),
                    _InfoRow(
                      label: 'Size',
                      value:
                          '${formatByteSize(info.fileSizeBytes)} '
                          '(${info.fileSizeBytes} bytes)',
                    ),
                    _InfoRow(label: 'Duration', value: info.durationLabel),
                    _InfoRow(label: 'Frames', value: '${info.frameCount}'),
                    _InfoRow(
                      label: 'Average bitrate',
                      value: '${info.averageBitrateKbps} kbps',
                    ),
                    _InfoRow(
                      label: 'Bitrate mode',
                      value: info.isVbr
                          ? 'Variable (VBR)'
                          : 'Constant ${info.constantBitrateKbps} kbps',
                    ),
                    _InfoRow(
                      label: 'Sample rate',
                      value: '${info.sampleRate} Hz',
                    ),
                    _InfoRow(
                      label: 'Channels',
                      value: info.channels == 1 ? 'Mono' : 'Stereo',
                    ),
                    _InfoRow(label: 'MPEG version', value: info.version.label),
                    _InfoRow(
                      label: 'VBR header',
                      value: info.hasVbrHeader ? 'Present' : 'None',
                    ),
                    _InfoRow(
                      label: 'ID3v2 tag',
                      value: info.hasId3v2 ? '${info.id3v2Size} bytes' : 'None',
                    ),
                    _InfoRow(
                      label: 'ID3v1 tag',
                      value: info.hasId3v1 ? 'Present' : 'None',
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}
