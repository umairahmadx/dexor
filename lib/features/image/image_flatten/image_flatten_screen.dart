import 'dart:io';

import 'package:flutter/material.dart';

import '../../../core/services/file_service.dart';
import '../core/tools/image_flatten.dart';

class ImageFlattenScreen extends StatefulWidget {
  const ImageFlattenScreen({super.key});

  @override
  State<ImageFlattenScreen> createState() => _ImageFlattenScreenState();
}

class _ImageFlattenScreenState extends State<ImageFlattenScreen> {
  final _colorController = TextEditingController(text: '#FFFFFF');
  File? _selectedFile;
  File? _resultFile;
  ImageFlattenResult? _result;
  bool _isProcessing = false;
  String _outputFormat = 'png';
  String _error = '';

  @override
  void dispose() {
    _colorController.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    final file = await FileService.pickImage();
    if (file == null) return;
    setState(() {
      _selectedFile = file;
      _resultFile = null;
      _result = null;
      _error = '';
    });
  }

  (int, int, int)? _parseColor() {
    var hex = _colorController.text.trim().replaceFirst('#', '');
    if (hex.length == 3) {
      hex = '${hex[0]}${hex[0]}${hex[1]}${hex[1]}${hex[2]}${hex[2]}';
    }
    if (!RegExp(r'^[0-9a-fA-F]{6}$').hasMatch(hex)) return null;
    return (
      int.parse(hex.substring(0, 2), radix: 16),
      int.parse(hex.substring(2, 4), radix: 16),
      int.parse(hex.substring(4, 6), radix: 16),
    );
  }

  Future<void> _apply() async {
    if (_selectedFile == null) return;
    final color = _parseColor();
    if (color == null) {
      setState(
        () => _error = 'Enter a valid hex background color, e.g. #FFFFFF.',
      );
      return;
    }
    setState(() {
      _isProcessing = true;
      _error = '';
    });
    try {
      final outcome = await ImageFlatten.applyFile(
        _selectedFile!,
        red: color.$1,
        green: color.$2,
        blue: color.$3,
        outputFormat: _outputFormat,
      );
      if (!mounted) return;
      setState(() {
        _resultFile = outcome.file;
        _result = outcome.result;
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Saved: ${outcome.file.path}')));
    } on FormatException catch (caught) {
      if (mounted) setState(() => _error = caught.message);
    } on ArgumentError catch (caught) {
      if (mounted) setState(() => _error = '${caught.message}');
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
    final color = _parseColor();
    return Scaffold(
      appBar: AppBar(title: const Text('Image Flatten Background')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Composite transparent and semi-transparent image pixels onto a '
            'solid background color and export an opaque PNG or JPEG.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _isProcessing ? null : _pickFile,
            icon: const Icon(Icons.image),
            label: Text(_selectedFile == null ? 'Pick Image' : 'Change Image'),
          ),
          if (_selectedFile != null) ...[
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Selected Image', style: theme.textTheme.labelMedium),
                    Text(_selectedFile!.path.split(RegExp(r'[\\/]')).last),
                    const SizedBox(height: 8),
                    Image.file(
                      _selectedFile!,
                      height: 140,
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),
          TextField(
            controller: _colorController,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: InputDecoration(
              labelText: 'Background color',
              helperText: 'Hex color, e.g. #FFFFFF or #000000.',
              border: const OutlineInputBorder(),
              suffixIcon: Padding(
                padding: const EdgeInsets.all(8),
                child: Container(
                  width: 24,
                  decoration: BoxDecoration(
                    color: color == null
                        ? Colors.grey
                        : Color.fromARGB(255, color.$1, color.$2, color.$3),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: theme.colorScheme.outlineVariant),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            initialValue: _outputFormat,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Output format',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(value: 'png', child: Text('PNG')),
              DropdownMenuItem(value: 'jpg', child: Text('JPEG')),
            ],
            onChanged: (value) =>
                setState(() => _outputFormat = value ?? 'png'),
          ),
          const SizedBox(height: 8),
          if (_error.isNotEmpty) ...[
            Text(
              _error,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
            const SizedBox(height: 8),
          ],
          FilledButton.icon(
            onPressed: _selectedFile == null || _isProcessing ? null : _apply,
            icon: _isProcessing
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.format_paint),
            label: const Text('Flatten Image'),
          ),
          if (result != null && _resultFile != null) ...[
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Flatten result',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Original: ${result.originalWidth}×'
                      '${result.originalHeight}',
                    ),
                    Text('Flattened pixels: ${result.flattenedPixels}'),
                    Text('Output format: ${_outputFormat.toUpperCase()}'),
                    const SizedBox(height: 8),
                    Image.file(
                      _resultFile!,
                      height: 140,
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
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
