import 'dart:io';

import 'package:flutter/material.dart';

import '../../../core/services/file_service.dart';
import '../../../core/widgets/shared_widgets.dart';
import '../core/tools/wav_tools.dart';

class WavStereoAnalyzerScreen extends StatefulWidget {
  const WavStereoAnalyzerScreen({super.key});

  @override
  State<WavStereoAnalyzerScreen> createState() =>
      _WavStereoAnalyzerScreenState();
}

class _WavStereoAnalyzerScreenState extends State<WavStereoAnalyzerScreen> {
  File? _selectedFile;
  WavInfo? _info;
  WavStereoStats? _stats;
  bool _isLoading = false;
  String _error = '';

  Future<void> _pickFile() async {
    final file = await FileService.pickWav();
    if (file == null) return;
    setState(() {
      _isLoading = true;
      _error = '';
      _stats = null;
    });
    try {
      final bytes = await file.readAsBytes();
      final info = inspectWav(bytes);
      final stats = analyzeWavStereo(bytes);
      if (!mounted) return;
      setState(() {
        _selectedFile = file;
        _info = info;
        _stats = stats;
      });
    } on FormatException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } on ArgumentError catch (error) {
      if (mounted) setState(() => _error = '${error.message}');
    } catch (error) {
      if (mounted) setState(() => _error = 'Error: $error');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String _rmsLabel(double value) => '${(value * 100).toStringAsFixed(2)}% FS';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final info = _info;
    final stats = _stats;
    return Scaffold(
      appBar: AppBar(title: const Text('WAV Stereo Analyzer')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Inspect stereo phase correlation, left/right levels, mid/side RMS '
            'energy, and stereo width of a PCM or IEEE float WAV file.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          if (_selectedFile != null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Selected WAV', style: theme.textTheme.labelMedium),
                    Text(_selectedFile!.path.split(RegExp(r'[\\/]')).last),
                    if (info != null) ...[
                      const SizedBox(height: 6),
                      Text('Duration: ${info.durationLabel}'),
                      Text(
                        '${info.formatLabel} · ${info.sampleRate} Hz · '
                        '${info.channelLabel} · ${info.bitrateLabel}',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ],
                ),
              ),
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
            label: Text(_selectedFile == null ? 'Pick WAV' : 'Change WAV'),
          ),
          if (_error.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              _error,
              style: theme.textTheme.bodyMedium?.copyWith(color: Colors.red),
            ),
          ],
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Stereo analysis',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (stats == null)
                    Text(
                      'Pick a stereo WAV file to inspect phase, correlation, and mid/side energy.',
                      style: theme.textTheme.bodySmall,
                    )
                  else ...[
                    _StatRow(label: 'Phase', value: stats.phaseLabel),
                    _StatRow(
                      label: 'Correlation',
                      value: stats.correlation.toStringAsFixed(3),
                    ),
                    _StatRow(
                      label: 'Left RMS',
                      value: _rmsLabel(stats.leftRms),
                    ),
                    _StatRow(
                      label: 'Right RMS',
                      value: _rmsLabel(stats.rightRms),
                    ),
                    _StatRow(label: 'Mid RMS', value: _rmsLabel(stats.midRms)),
                    _StatRow(
                      label: 'Side RMS',
                      value: _rmsLabel(stats.sideRms),
                    ),
                    _StatRow(
                      label: 'Stereo width',
                      value: stats.stereoWidth.toStringAsFixed(3),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(
            info: stats == null
                ? ['Awaiting stereo WAV']
                : [
                    '${stats.frameCount} frame(s)',
                    '${stats.sampleRate} Hz',
                    stats.phaseLabel,
                  ],
          ),
        ],
      ),
    );
  }
}

class _StatRow extends StatelessWidget {
  const _StatRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(label, style: theme.textTheme.bodyMedium)),
          Text(value, style: theme.textTheme.bodyMedium),
        ],
      ),
    );
  }
}
