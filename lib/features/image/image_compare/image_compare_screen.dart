import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/services/file_service.dart';
import '../core/tools/image_compare.dart';

class ImageCompareScreen extends StatefulWidget {
  const ImageCompareScreen({super.key});

  @override
  State<ImageCompareScreen> createState() => _ImageCompareScreenState();
}

class _ImageCompareScreenState extends State<ImageCompareScreen> {
  File? _firstFile;
  File? _secondFile;
  File? _diffFile;
  ImageCompareResult? _result;
  int _threshold = 16;
  bool _isProcessing = false;
  String _error = '';

  Future<void> _pickFirst() async {
    final file = await FileService.pickImage();
    if (file == null) return;
    setState(() {
      _firstFile = file;
      _result = null;
      _diffFile = null;
      _error = '';
    });
  }

  Future<void> _pickSecond() async {
    final file = await FileService.pickImage();
    if (file == null) return;
    setState(() {
      _secondFile = file;
      _result = null;
      _diffFile = null;
      _error = '';
    });
  }

  Future<void> _compare() async {
    if (_firstFile == null || _secondFile == null) return;
    setState(() {
      _isProcessing = true;
      _error = '';
    });
    try {
      final firstBytes = await _firstFile!.readAsBytes();
      final secondBytes = await _secondFile!.readAsBytes();
      final result = ImageCompare.compareBytes(
        firstBytes,
        secondBytes,
        threshold: _threshold,
      );
      final directory = await getApplicationDocumentsDirectory();
      final fileName =
          'image_diff_${DateTime.now().millisecondsSinceEpoch}.png';
      final file = File('${directory.path}/$fileName');
      await file.writeAsBytes(ImageCompare.encodePng(result.diffImage));
      if (!mounted) return;
      setState(() {
        _result = result;
        _diffFile = file;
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
      appBar: AppBar(title: const Text('Image Compare')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Expanded(
                child: _ImagePickerCard(
                  label: 'Original image',
                  file: _firstFile,
                  onPick: _pickFirst,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _ImagePickerCard(
                  label: 'Modified image',
                  file: _secondFile,
                  onPick: _pickSecond,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Difference threshold: $_threshold',
            style: theme.textTheme.titleSmall,
          ),
          Slider(
            value: _threshold.toDouble(),
            min: 0,
            max: 100,
            divisions: 100,
            label: '$_threshold',
            onChanged: (value) => setState(() => _threshold = value.round()),
          ),
          Text(
            'Higher thresholds ignore subtle compression noise.',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed:
                _isProcessing || _firstFile == null || _secondFile == null
                ? null
                : _compare,
            icon: _isProcessing
                ? const SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.compare),
            label: const Text('Compare Images'),
          ),
          if (_error.isNotEmpty) ...[
            const SizedBox(height: 16),
            Card(
              color: theme.colorScheme.errorContainer,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  _error,
                  style: TextStyle(color: theme.colorScheme.onErrorContainer),
                ),
              ),
            ),
          ],
          if (result != null && _diffFile != null) ...[
            const SizedBox(height: 24),
            Text('Comparison Result', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      result.identical
                          ? 'Images are identical within the threshold.'
                          : '${result.changedPixels} of ${result.totalPixels} pixels changed '
                                '(${result.percentChanged.toStringAsFixed(2)}%).',
                      style: theme.textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Size: ${result.width} × ${result.height} · '
                      'Max channel difference: ${result.maxChannelDifference} · '
                      'Mean difference: ${result.meanDifference.toStringAsFixed(2)}',
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 12),
                    Image.file(
                      _diffFile!,
                      height: 220,
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Changed pixels are highlighted in red; unchanged pixels are light gray.',
                      style: TextStyle(fontSize: 12),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        FilledButton.tonalIcon(
                          onPressed: () => FileService.share(_diffFile!),
                          icon: const Icon(Icons.share),
                          label: const Text('Share'),
                        ),
                        FilledButton.tonalIcon(
                          onPressed: () => FileService.open(_diffFile!),
                          icon: const Icon(Icons.open_in_new),
                          label: const Text('Open'),
                        ),
                      ],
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

class _ImagePickerCard extends StatelessWidget {
  const _ImagePickerCard({
    required this.label,
    required this.file,
    required this.onPick,
  });

  final String label;
  final File? file;
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(label, style: theme.textTheme.labelMedium),
            const SizedBox(height: 8),
            if (file != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.file(
                  file!,
                  height: 120,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => const SizedBox(height: 120),
                ),
              )
            else
              const SizedBox(
                height: 120,
                child: Center(child: Icon(Icons.image_outlined, size: 40)),
              ),
            if (file != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  file!.path.split('/').last,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall,
                ),
              ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: onPick,
              icon: const Icon(Icons.photo_library_outlined),
              label: Text(file == null ? 'Choose' : 'Replace'),
            ),
          ],
        ),
      ),
    );
  }
}
