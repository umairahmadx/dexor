import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/services/file_service.dart';
import '../core/tools/image_histogram.dart';

class ImageHistogramScreen extends StatefulWidget {
  const ImageHistogramScreen({super.key});

  @override
  State<ImageHistogramScreen> createState() => _ImageHistogramScreenState();
}

class _ImageHistogramScreenState extends State<ImageHistogramScreen> {
  File? _selectedFile;
  ImageHistogramResult? _result;
  String _error = '';
  bool _isProcessing = false;

  Future<void> _pickFile() async {
    final file = await FileService.pickImage();
    if (file == null) return;
    setState(() {
      _selectedFile = file;
      _result = null;
      _error = '';
    });
    await _analyze();
  }

  Future<void> _analyze() async {
    final file = _selectedFile;
    if (file == null) return;
    setState(() {
      _isProcessing = true;
      _error = '';
    });
    try {
      final result = await ImageHistogram.analyzeFile(file);
      if (!mounted) return;
      setState(() {
        _result = result;
        _error = result.totalPixels == 0
            ? 'Image contains only transparent pixels.'
            : '';
      });
    } on FormatException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (error) {
      if (mounted) setState(() => _error = 'Error: $error');
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final result = _result;
    return Scaffold(
      appBar: AppBar(title: const Text('Image Histogram')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          FilledButton.icon(
            onPressed: _isProcessing ? null : _pickFile,
            icon: const Icon(Icons.bar_chart),
            label: Text(_selectedFile == null ? 'Pick Image' : 'Change Image'),
          ),
          if (_selectedFile != null) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.file(
                _selectedFile!,
                height: 160,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => const SizedBox(height: 120),
              ),
            ),
          ],
          if (_isProcessing)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            ),
          if (_error.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              _error,
              style: theme.textTheme.bodySmall?.copyWith(color: Colors.red),
            ),
          ],
          if (result != null && result.totalPixels > 0) ...[
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'RGB Histogram',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 200,
                      child: CustomPaint(
                        painter: _HistogramPainter(
                          result: result,
                          gridColor: theme.colorScheme.outlineVariant,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${result.totalPixels} pixels sampled '
                      '(${result.sampledWidth}×${result.sampledHeight}) · '
                      'Shadows left, highlights right',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                _ChannelCard(
                  label: 'Red',
                  color: Colors.red,
                  channel: result.red,
                  totalPixels: result.totalPixels,
                ),
                _ChannelCard(
                  label: 'Green',
                  color: Colors.green,
                  channel: result.green,
                  totalPixels: result.totalPixels,
                ),
                _ChannelCard(
                  label: 'Blue',
                  color: Colors.blue,
                  channel: result.blue,
                  totalPixels: result.totalPixels,
                ),
                _ChannelCard(
                  label: 'Luminance',
                  color: Colors.grey,
                  channel: result.luminance,
                  totalPixels: result.totalPixels,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _ChannelCard extends StatelessWidget {
  const _ChannelCard({
    required this.label,
    required this.color,
    required this.channel,
    required this.totalPixels,
  });

  final String label;
  final Color color;
  final HistogramChannel channel;
  final int totalPixels;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: SizedBox(
        width: 170,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    label,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Mean: ${channel.mean.toStringAsFixed(1)}',
                style: theme.textTheme.bodySmall,
              ),
              Text(
                'Min / Max: ${channel.minValue} / ${channel.maxValue}',
                style: theme.textTheme.bodySmall,
              ),
              Text(
                'Clipped: ${(channel.blackRatio(totalPixels) * 100).toStringAsFixed(1)}% dark, '
                '${(channel.whiteRatio(totalPixels) * 100).toStringAsFixed(1)}% light',
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HistogramPainter extends CustomPainter {
  const _HistogramPainter({required this.result, required this.gridColor});

  final ImageHistogramResult result;
  final Color gridColor;

  void _drawChannel(Canvas canvas, Size size, List<int> counts, Color color, double maxCount) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    final path = Path();
    for (var index = 0; index < 256; index++) {
      final x = index / 255 * size.width;
      final y = size.height - (counts[index] / maxCount) * size.height;
      if (index == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(path, paint);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    for (var step = 1; step < 4; step++) {
      final y = size.height * step / 4;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
    for (var step = 1; step < 4; step++) {
      final x = size.width * step / 4;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    final maxCount = math.max(
      1,
      math.max(
        result.red.peakCount,
        math.max(result.green.peakCount, result.blue.peakCount),
      ),
    );
    _drawChannel(canvas, size, result.red.counts, Colors.red, maxCount.toDouble());
    _drawChannel(canvas, size, result.green.counts, Colors.green, maxCount.toDouble());
    _drawChannel(canvas, size, result.blue.counts, Colors.blue, maxCount.toDouble());
  }

  @override
  bool shouldRepaint(covariant _HistogramPainter oldDelegate) {
    return oldDelegate.result != result || oldDelegate.gridColor != gridColor;
  }
}
