import 'dart:io';

import 'package:flutter/material.dart';

import '../../../core/services/file_service.dart';
import '../../../core/widgets/shared_widgets.dart';
import '../core/audio_helpers.dart';
import '../core/tools/wav_tools.dart';

String formatWavInfoReport(WavInfo info, {String? fileName}) => [
  if (fileName != null && fileName.isNotEmpty) 'File: $fileName',
  'Size: ${formatByteSize(info.fileSizeBytes)} (${info.fileSizeBytes} bytes)',
  'Duration: ${info.durationLabel}',
  'Format: ${info.formatLabel}',
  'Encoding: ${info.formatName}',
  'Channels: ${info.channelLabel}',
  'Sample rate: ${info.sampleRate} Hz',
  'Bit depth: ${info.bitsPerSample}-bit',
  'Frames: ${info.frameCount}',
  'Block align: ${info.blockAlign} bytes',
  'Byte rate: ${info.byteRate} B/s (${info.bitrateLabel})',
  'Data size: ${formatByteSize(info.dataSizeBytes)} '
      '(${info.dataSizeBytes} bytes)',
].join('\n');

class WavInfoScreen extends StatefulWidget {
  const WavInfoScreen({super.key});

  @override
  State<WavInfoScreen> createState() => _WavInfoScreenState();
}

class _WavInfoScreenState extends State<WavInfoScreen> {
  File? _selectedFile;
  WavInfo? _info;
  bool _isLoading = false;
  String _error = '';

  Future<void> _pickFile() async {
    final file = await FileService.pickWav();
    if (file == null) return;
    setState(() {
      _selectedFile = file;
      _info = null;
      _isLoading = true;
      _error = '';
    });
    try {
      final info = inspectWav(await file.readAsBytes());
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final info = _info;
    final file = _selectedFile;
    final report = info != null && file != null
        ? formatWavInfoReport(info, fileName: _fileName(file))
        : '';
    return Scaffold(
      appBar: AppBar(
        title: const Text('WAV Info Viewer'),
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
            'Inspect WAV header details, sample format, channel layout, '
            'duration, frame count, and data sizes without modifying the file.',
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
                : const Icon(Icons.graphic_eq),
            label: Text(file == null ? 'Pick WAV' : 'Change WAV'),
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
                    _WavInfoRow(label: 'File', value: _fileName(file)),
                    _WavInfoRow(
                      label: 'Size',
                      value:
                          '${formatByteSize(info.fileSizeBytes)} '
                          '(${info.fileSizeBytes} bytes)',
                    ),
                    _WavInfoRow(label: 'Duration', value: info.durationLabel),
                    _WavInfoRow(label: 'Format', value: info.formatLabel),
                    _WavInfoRow(label: 'Encoding', value: info.formatName),
                    _WavInfoRow(label: 'Channels', value: info.channelLabel),
                    _WavInfoRow(
                      label: 'Sample rate',
                      value: '${info.sampleRate} Hz',
                    ),
                    _WavInfoRow(
                      label: 'Bit depth',
                      value: '${info.bitsPerSample}-bit',
                    ),
                    _WavInfoRow(label: 'Frames', value: '${info.frameCount}'),
                    _WavInfoRow(
                      label: 'Block align',
                      value: '${info.blockAlign} bytes',
                    ),
                    _WavInfoRow(
                      label: 'Byte rate',
                      value: '${info.byteRate} B/s (${info.bitrateLabel})',
                    ),
                    _WavInfoRow(
                      label: 'Data size',
                      value:
                          '${formatByteSize(info.dataSizeBytes)} '
                          '(${info.dataSizeBytes} bytes)',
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

class _WavInfoRow extends StatelessWidget {
  const _WavInfoRow({required this.label, required this.value});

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
            width: 120,
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(child: SelectableText(value)),
        ],
      ),
    );
  }
}
