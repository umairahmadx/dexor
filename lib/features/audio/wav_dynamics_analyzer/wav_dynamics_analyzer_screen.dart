import 'dart:io';

import 'package:flutter/material.dart';

import '../../../core/services/file_service.dart';
import '../../../core/widgets/shared_widgets.dart';
import '../core/tools/wav_tools.dart';

class WavDynamicsAnalyzerScreen extends StatefulWidget {
  const WavDynamicsAnalyzerScreen({super.key});

  @override
  State<WavDynamicsAnalyzerScreen> createState() =>
      _WavDynamicsAnalyzerScreenState();
}

class _WavDynamicsAnalyzerScreenState extends State<WavDynamicsAnalyzerScreen> {
  File? _selectedFile;
  WavInfo? _info;
  WavDynamicsStats? _stats;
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
      final stats = analyzeWavDynamics(bytes);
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

  String _dbLabel(double value) {
    if (value <= -120) return '-∞ dBFS';
    return '${value.toStringAsFixed(2)} dBFS';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final info = _info;
    final stats = _stats;
    return Scaffold(
      appBar: AppBar(title: const Text('WAV Dynamics Analyzer')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Measure peak and RMS levels, crest factor, headroom, and clipped '
            'samples in PCM or IEEE float WAV audio.',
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
                : const Icon(Icons.equalizer),
            label: Text(_selectedFile == null ? 'Pick WAV' : 'Change WAV'),
          ),
          if (_error.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              _error,
              style: theme.textTheme.bodyMedium?.copyWith(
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
                  Text(
                    'Dynamics analysis',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (stats == null)
                    Text(
                      'Pick a WAV file to inspect its peak, RMS, crest factor, and clipping.',
                      style: theme.textTheme.bodySmall,
                    )
                  else ...[
                    _DynamicsStatRow(
                      label: 'Peak level',
                      value: _dbLabel(stats.peakDbfs),
                    ),
                    _DynamicsStatRow(
                      label: 'RMS level',
                      value: _dbLabel(stats.rmsDbfs),
                    ),
                    _DynamicsStatRow(
                      label: 'Crest factor',
                      value: '${stats.crestFactorDb.toStringAsFixed(2)} dB',
                    ),
                    _DynamicsStatRow(
                      label: 'Headroom',
                      value:
                          '${(-stats.peakDbfs).clamp(0.0, 120.0).toStringAsFixed(2)} dB',
                    ),
                    _DynamicsStatRow(
                      label: 'Clipped samples',
                      value: '${stats.clippedSamples}',
                    ),
                    _DynamicsStatRow(
                      label: 'Sample format',
                      value:
                          '${stats.bitsPerSample}-bit · ${stats.channels} ch · ${stats.sampleRate} Hz',
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(
            info: stats == null
                ? ['Awaiting WAV']
                : [
                    '${stats.frameCount} frame(s)',
                    '${stats.sampleRate} Hz',
                    'Peak ${_dbLabel(stats.peakDbfs)}',
                  ],
          ),
        ],
      ),
    );
  }
}

class _DynamicsStatRow extends StatelessWidget {
  const _DynamicsStatRow({required this.label, required this.value});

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
