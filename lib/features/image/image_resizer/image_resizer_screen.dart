import 'dart:io';

import 'package:flutter/material.dart';

import '../../../core/services/file_service.dart';
import '../core/tools/image_resizer.dart';

class ImageResizerScreen extends StatefulWidget {
  const ImageResizerScreen({super.key});

  @override
  State<ImageResizerScreen> createState() => _ImageResizerScreenState();
}

class _ImageResizerScreenState extends State<ImageResizerScreen> {
  File? _selectedFile;
  File? _resultFile;
  bool _isProcessing = false;
  int? _width;
  int? _height;
  int _maxDimension = 8000;
  int _quality = 90;
  int? _maxFileSizeKB;
  bool _maintainAspect = true;
  String _outputFormat = 'jpg';

  Future<void> _pickFile() async {
    final file = await FileService.pickImage();
    if (file != null) {
      setState(() {
        _selectedFile = file;
        _resultFile = null;
      });
    }
  }

  bool get _hasTarget =>
      (_width != null && _width! > 0) || (_height != null && _height! > 0);

  Future<void> _resize() async {
    if (_selectedFile == null || !_hasTarget) return;
    setState(() => _isProcessing = true);

    try {
      final config = ResizeConfig(
        targetWidth: _width != null && _width! > 0 ? _width : null,
        targetHeight: _height != null && _height! > 0 ? _height : null,
        maxDimension: _maxDimension,
        maxFileSizeKB: _maxFileSizeKB ?? 0,
        maintainAspect: _maintainAspect,
      );
      final result = await ImageResizer.resize(
        inputFile: _selectedFile!,
        config: config,
        outputFormat: _outputFormat,
        jpgQuality: _quality,
      );

      if (mounted) {
        setState(() => _resultFile = result);
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Resized: ${result.path}')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Image Resizer')),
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
                  ],
                ),
              ),
            ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _isProcessing ? null : _pickFile,
            icon: const Icon(Icons.image),
            label: const Text('Pick Image'),
          ),
          const SizedBox(height: 24),
          Text('Target Dimensions', style: theme.textTheme.titleMedium),
          Row(
            children: [
              Expanded(
                child: TextField(
                  decoration: InputDecoration(
                    labelText: 'Width (px)',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  keyboardType: TextInputType.number,
                  onChanged: (v) => setState(() => _width = int.tryParse(v)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  decoration: InputDecoration(
                    labelText: 'Height (px)',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  keyboardType: TextInputType.number,
                  onChanged: (v) => setState(() => _height = int.tryParse(v)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: const Text('Preserve aspect ratio'),
            subtitle: const Text(
              'When both width and height are set, fit within the box.',
            ),
            value: _maintainAspect,
            onChanged: (v) => setState(() => _maintainAspect = v),
          ),
          const SizedBox(height: 8),
          Text('Max Dimension', style: theme.textTheme.titleMedium),
          Slider(
            value: _maxDimension.toDouble(),
            min: 512,
            max: 8000,
            divisions: 15,
            label: '$_maxDimension px',
            onChanged: (v) => setState(() => _maxDimension = v.toInt()),
          ),
          const SizedBox(height: 16),
          Text(
            'JPEG / WebP quality: $_quality%',
            style: theme.textTheme.titleMedium,
          ),
          Slider(
            value: _quality.toDouble(),
            min: 10,
            max: 100,
            divisions: 90,
            label: '$_quality%',
            onChanged: (v) => setState(() => _quality = v.toInt()),
          ),
          const SizedBox(height: 8),
          TextField(
            decoration: const InputDecoration(
              labelText: 'Max file size (KB, JPG only)',
              helperText: 'Optional; lowers quality until the target fits.',
              border: OutlineInputBorder(),
            ),
            keyboardType: TextInputType.number,
            onChanged: (v) {
              final parsed = int.tryParse(v);
              setState(
                () => _maxFileSizeKB = parsed != null && parsed > 0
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
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _isProcessing || _selectedFile == null || !_hasTarget
                ? null
                : _resize,
            child: _isProcessing
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Resize'),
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
                    Image.file(
                      _resultFile!,
                      height: 180,
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${_resultFile!.path.split('/').last} · '
                      '${(File(_resultFile!.path).lengthSync() / 1024).toStringAsFixed(1)} KB',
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
