import 'dart:io';

import 'package:flutter/material.dart';

import '../../../core/services/file_service.dart';
import '../../../core/widgets/shared_widgets.dart';
import '../core/tools/dtmf_decoder.dart';

class DtmfDecoderScreen extends StatefulWidget {
  const DtmfDecoderScreen({super.key});

  @override
  State<DtmfDecoderScreen> createState() => _DtmfDecoderScreenState();
}

class _DtmfDecoderScreenState extends State<DtmfDecoderScreen> {
  File? _selectedFile;
  DtmfDecodeResult? _result;
  bool _isLoading = false;
  String _error = '';

  Future<void> _pickFile() async {
    final file = await FileService.pickWav();
    if (file == null) return;
    setState(() {
      _selectedFile = file;
      _result = null;
      _isLoading = true;
      _error = '';
    });
    try {
      final result = decodeDtmfWav(await file.readAsBytes());
      if (!mounted) return;
      setState(() => _result = result);
    } on FormatException catch (caught) {
      if (mounted) setState(() => _error = caught.message);
    } on ArgumentError catch (caught) {
      if (mounted) setState(() => _error = '${caught.message}');
    } catch (error) {
      if (mounted) setState(() => _error = 'Error: $error');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final result = _result;
    final file = _selectedFile;
    final report = result == null
        ? ''
        : 'Digits: ${result.isEmpty ? '(none)' : result.digits}\n'
              'Sample rate: ${result.sampleRate} Hz\n'
              'Duration: ${result.durationLabel}\n'
              'Tone frames: ${result.toneFrameCount} / ${result.frameCount}';
    return Scaffold(
      appBar: AppBar(
        title: const Text('DTMF Decoder'),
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
            'Decode dual-tone multi-frequency digits from a PCM or IEEE float '
            'WAV recording using Goertzel tone detection.',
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
            label: Text(file == null ? 'Pick WAV file' : 'Change WAV file'),
          ),
          if (file != null) ...[
            const SizedBox(height: 8),
            Text(
              file.path.split(RegExp(r'[\\/]')).last,
              style: theme.textTheme.bodySmall,
            ),
          ],
          if (_error.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              _error,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ],
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Decoded DTMF',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: report),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (result != null) ...[
                    _detailRow(theme, 'Digits', result.digitsLabel),
                    _detailRow(theme, 'Sample rate', '${result.sampleRate} Hz'),
                    _detailRow(theme, 'Duration', result.durationLabel),
                    _detailRow(
                      theme,
                      'Tone frames',
                      '${result.toneFrameCount} / ${result.frameCount}',
                    ),
                  ] else
                    Text(
                      'Pick a WAV file to decode DTMF tones.',
                      style: theme.textTheme.bodyMedium,
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _detailRow(ThemeData theme, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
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
          Expanded(
            child: Text(
              value,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontFamily: 'monospace',
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
