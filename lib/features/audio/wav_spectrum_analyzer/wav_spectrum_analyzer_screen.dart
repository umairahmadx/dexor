import 'dart:io';

import 'package:flutter/material.dart';

import '../../../core/services/file_service.dart';
import '../../../core/widgets/shared_widgets.dart';
import '../core/tools/wav_tools.dart';

class WavSpectrumAnalyzerScreen extends StatefulWidget {
  const WavSpectrumAnalyzerScreen({super.key});

  @override
  State<WavSpectrumAnalyzerScreen> createState() =>
      _WavSpectrumAnalyzerScreenState();
}

class _WavSpectrumAnalyzerScreenState extends State<WavSpectrumAnalyzerScreen> {
  File? _selectedFile;
  WavInfo? _info;
  WavSpectrumStats? _stats;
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
      final stats = analyzeWavSpectrum(bytes);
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

  String _frequencyLabel(double value) {
    if (value >= 1000) return '${(value / 1000).toStringAsFixed(2)} kHz';
    return '${value.toStringAsFixed(1)} Hz';
  }

  String _percentLabel(double value) => '${(value * 100).toStringAsFixed(1)}%';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final info = _info;
    final stats = _stats;
    return Scaffold(
      appBar: AppBar(title: const Text('WAV Spectrum Analyzer')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Analyze WAV audio with a Hann-windowed FFT to find the dominant '
            'frequency, spectral centroid, and low/mid/high energy balance.',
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
                    'Spectrum analysis',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (stats == null)
                    Text(
                      'Pick a WAV file to analyze its frequency spectrum.',
                      style: theme.textTheme.bodySmall,
                    )
                  else ...[
                    SizedBox(
                      height: 120,
                      width: double.infinity,
                      child: CustomPaint(
                        painter: _SpectrumPainter(
                          values: stats.spectrum,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _SpectrumStatRow(
                      label: 'Dominant frequency',
                      value: _frequencyLabel(stats.dominantFrequencyHz),
                    ),
                    _SpectrumStatRow(
                      label: 'Spectral centroid',
                      value: _frequencyLabel(stats.spectralCentroidHz),
                    ),
                    _SpectrumStatRow(
                      label: 'Low energy (<250 Hz)',
                      value: _percentLabel(stats.lowEnergyRatio),
                    ),
                    _SpectrumStatRow(
                      label: 'Mid energy (250 Hz–4 kHz)',
                      value: _percentLabel(stats.midEnergyRatio),
                    ),
                    _SpectrumStatRow(
                      label: 'High energy (>4 kHz)',
                      value: _percentLabel(stats.highEnergyRatio),
                    ),
                    _SpectrumStatRow(
                      label: 'RMS level',
                      value: '${_percentLabel(stats.rms)} FS',
                    ),
                    _SpectrumStatRow(
                      label: 'FFT size',
                      value: '${stats.fftSize} samples',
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
                    '${stats.fftSize}-point FFT',
                  ],
          ),
        ],
      ),
    );
  }
}

class _SpectrumStatRow extends StatelessWidget {
  const _SpectrumStatRow({required this.label, required this.value});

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

class _SpectrumPainter extends CustomPainter {
  const _SpectrumPainter({required this.values, required this.color});

  final List<double> values;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty || size.width <= 0 || size.height <= 0) return;
    const gap = 2.0;
    final barWidth = (size.width - gap * (values.length - 1)) / values.length;
    if (barWidth <= 0) return;
    final paint = Paint()..color = color;
    for (var index = 0; index < values.length; index++) {
      final height = (values[index].clamp(0.0, 1.0) * size.height).toDouble();
      if (height <= 0) continue;
      final left = index * (barWidth + gap);
      canvas.drawRect(
        Rect.fromLTWH(left, size.height - height, barWidth, height),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SpectrumPainter oldDelegate) =>
      oldDelegate.values != values || oldDelegate.color != color;
}
