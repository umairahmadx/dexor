import 'dart:io';

import 'package:flutter/material.dart';

import '../../../core/services/file_service.dart';
import '../core/tools/image_compressor.dart';

class ImageCompressorScreen extends StatefulWidget {
  const ImageCompressorScreen({super.key});

  @override
  State<ImageCompressorScreen> createState() => _ImageCompressorScreenState();
}

class _ImageCompressorScreenState extends State<ImageCompressorScreen> {
  File? _selectedFile;
  File? _resultFile;
  int? _inputKB;
  bool _isProcessing = false;
  int _quality = 85;
  int? _targetSizeKB;
  int? _maxInputSizeKB;
  String _outputFormat = 'jpg';
  Map<String, int> _previewSizes = const {};
  bool _loadingPreview = false;

  Future<void> _pickFile() async {
    final file = await FileService.pickImage();
    if (file == null) return;
    final length = await file.length();
    if (!mounted) return;
    setState(() {
      _selectedFile = file;
      _resultFile = null;
      _inputKB = (length / 1024).round();
      _previewSizes = const {};
    });
  }

  Future<void> _compress() async {
    if (_selectedFile == null) return;
    setState(() => _isProcessing = true);

    try {
      final config = CompressConfig(
        quality: _quality,
        targetSizeKB: _targetSizeKB,
        maxInputSizeKB: _maxInputSizeKB ?? 0,
      );
      final result = await ImageCompressor.compress(
        inputFile: _selectedFile!,
        config: config,
        outputFormat: _outputFormat,
      );

      if (mounted) {
        setState(() => _resultFile = result);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Compressed: ${result.path}')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<void> _loadPreviewSizes() async {
    if (_selectedFile == null || _loadingPreview) return;
    setState(() => _loadingPreview = true);
    try {
      final sizes = await ImageCompressor.previewSizes(_selectedFile!);
      if (mounted) setState(() => _previewSizes = sizes);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) setState(() => _loadingPreview = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final resultKB = _resultFile == null
        ? null
        : (File(_resultFile!.path).lengthSync() / 1024).round();

    return Scaffold(
      appBar: AppBar(title: const Text('Image Compressor')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_selectedFile != null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Selected File', style: theme.textTheme.labelMedium),
                    Text(_selectedFile!.path.split('/').last),
                    if (_inputKB != null)
                      Text(
                        'Input size: $_inputKB KB',
                        style: theme.textTheme.bodySmall,
                      ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: _isProcessing ? null : _pickFile,
                icon: const Icon(Icons.image),
                label: const Text('Pick Image'),
              ),
              OutlinedButton.icon(
                onPressed: _selectedFile == null || _loadingPreview
                    ? null
                    : _loadPreviewSizes,
                icon: const Icon(Icons.analytics_outlined),
                label: const Text('Preview sizes'),
              ),
            ],
          ),
          if (_previewSizes.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'Estimated size at quality 30/60/90: '
                '${_previewSizes.entries.map((e) => '${e.key} ${e.value} KB').join(' · ')}',
                style: theme.textTheme.bodySmall,
              ),
            ),
          const SizedBox(height: 24),
          Text('Quality', style: theme.textTheme.titleMedium),
          Slider(
            value: _quality.toDouble(),
            min: 10,
            max: 100,
            divisions: 90,
            label: '$_quality%',
            onChanged: (v) => setState(() => _quality = v.toInt()),
          ),
          const SizedBox(height: 16),
          Text('Target Size (KB)', style: theme.textTheme.titleMedium),
          TextField(
            decoration: const InputDecoration(
              labelText: 'Leave empty for no target',
              border: OutlineInputBorder(),
            ),
            keyboardType: TextInputType.number,
            onChanged: (v) {
              final parsed = int.tryParse(v);
              setState(
                () => _targetSizeKB = parsed != null && parsed > 0
                    ? parsed
                    : null,
              );
            },
          ),
          const SizedBox(height: 16),
          TextField(
            decoration: const InputDecoration(
              labelText: 'Max input size (KB, 0 = unlimited)',
              border: OutlineInputBorder(),
            ),
            keyboardType: TextInputType.number,
            onChanged: (v) {
              final parsed = int.tryParse(v);
              setState(
                () => _maxInputSizeKB = parsed != null && parsed > 0
                    ? parsed
                    : null,
              );
            },
          ),
          const SizedBox(height: 16),
          Text('Output Format', style: theme.textTheme.titleMedium),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'jpg', label: Text('JPG')),
              ButtonSegment(value: 'png', label: Text('PNG')),
              ButtonSegment(value: 'webp', label: Text('WebP')),
            ],
            selected: {_outputFormat},
            onSelectionChanged: (v) => setState(() => _outputFormat = v.first),
          ),
          if (_outputFormat == 'png' && _targetSizeKB != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'PNG is lossless, so target size does not reduce PNG output.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: Colors.orange,
                ),
              ),
            ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _isProcessing || _selectedFile == null
                ? null
                : _compress,
            child: _isProcessing
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Compress'),
          ),
          if (_resultFile != null) ...[
            const SizedBox(height: 24),
            Text('Result', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_outputFormat != 'webp')
                      Image.file(
                        _resultFile!,
                        height: 180,
                        fit: BoxFit.contain,
                        errorBuilder: (_, _, _) => const SizedBox.shrink(),
                      ),
                    const SizedBox(height: 8),
                    Text(
                      '$_inputKB KB → $resultKB KB'
                      '${_inputKB != null && resultKB != null && _inputKB! > 0 ? ' (${((resultKB - _inputKB!) / _inputKB! * 100).toStringAsFixed(1)}%)' : ''}',
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        FilledButton.tonalIcon(
                          onPressed: () => FileService.share(_resultFile!),
                          icon: const Icon(Icons.share),
                          label: const Text('Share'),
                        ),
                        FilledButton.tonalIcon(
                          onPressed: () => FileService.open(_resultFile!),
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
