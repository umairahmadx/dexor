import 'dart:io';

import 'package:flutter/material.dart';

import '../../../core/services/file_service.dart';
import '../core/tools/heic_converter.dart';
import '../core/tools/image_converter.dart';

class ImageConverterScreen extends StatefulWidget {
  const ImageConverterScreen({super.key});

  @override
  State<ImageConverterScreen> createState() => _ImageConverterScreenState();
}

class _ImageConverterScreenState extends State<ImageConverterScreen> {
  File? _selectedFile;
  File? _resultFile;
  bool _isProcessing = false;
  ImageFormat _selectedFormat = ImageFormat.jpg;
  int _quality = 85;

  Future<void> _pickFile() async {
    final file = await FileService.pickImage();
    if (file != null) {
      setState(() {
        _selectedFile = file;
        _resultFile = null;
      });
    }
  }

  Future<void> _convert() async {
    if (_selectedFile == null) return;
    setState(() => _isProcessing = true);

    try {
      var source = _selectedFile!;
      final lower = source.path.toLowerCase();
      if (lower.endsWith('.heic') || lower.endsWith('.heif')) {
        source = await HeicConverter.toJpg(heicFile: source, quality: _quality);
      }
      final result = await ImageConverter.convert(
        inputFile: source,
        toFormat: _selectedFormat,
        quality: _quality,
      );

      if (mounted) {
        setState(() => _resultFile = result);
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Converted: ${result.path}')));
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
      appBar: AppBar(title: const Text('Image Converter')),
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
          Text('Output Format', style: theme.textTheme.titleMedium),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: ImageFormat.values.map((format) {
              return ChoiceChip(
                selected: _selectedFormat == format,
                onSelected: (v) {
                  if (v) setState(() => _selectedFormat = format);
                },
                label: Text(format.name.toUpperCase()),
              );
            }).toList(),
          ),
          const SizedBox(height: 24),
          if (_selectedFormat == ImageFormat.jpg ||
              _selectedFormat == ImageFormat.webp) ...[
            Text('Quality: $_quality%', style: theme.textTheme.titleMedium),
            Slider(
              value: _quality.toDouble(),
              min: 10,
              max: 100,
              divisions: 90,
              label: '$_quality%',
              onChanged: (v) => setState(() => _quality = v.toInt()),
            ),
            const SizedBox(height: 24),
          ],
          FilledButton(
            onPressed: _isProcessing || _selectedFile == null ? null : _convert,
            child: _isProcessing
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Convert'),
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
                      '${(_resultFile!.lengthSync() / 1024).toStringAsFixed(1)} KB',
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
