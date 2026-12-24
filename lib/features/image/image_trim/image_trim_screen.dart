import 'dart:io';

import 'package:flutter/material.dart';

import '../../../core/services/file_service.dart';
import '../core/tools/image_trim.dart';

class ImageTrimScreen extends StatefulWidget {
  const ImageTrimScreen({super.key});

  @override
  State<ImageTrimScreen> createState() => _ImageTrimScreenState();
}

class _ImageTrimScreenState extends State<ImageTrimScreen> {
  final _colorController = TextEditingController(text: '#FFFFFF');
  File? _selectedFile;
  File? _resultFile;
  ImageTrimResult? _result;
  bool _isProcessing = false;
  String _mode = 'transparent';
  double _tolerance = 0;
  double _padding = 0;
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
    final trimTransparent = _mode == 'transparent';
    var red = 255;
    var green = 255;
    var blue = 255;
    if (!trimTransparent) {
      final color = _parseColor();
      if (color == null) {
        setState(
          () => _error = 'Enter a valid hex background color, e.g. #FFFFFF.',
        );
        return;
      }
      red = color.$1;
      green = color.$2;
      blue = color.$3;
    }
    setState(() {
      _isProcessing = true;
      _error = '';
    });
    try {
      final outcome = await ImageTrim.applyFile(
        _selectedFile!,
        tolerance: _tolerance.round(),
        trimTransparent: trimTransparent,
        red: red,
        green: green,
        blue: blue,
        padding: _padding.round(),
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
      appBar: AppBar(title: const Text('Image Trim Transparent Borders')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Automatically crop transparent or uniform-color borders from an '
            'image, with tolerance, padding, and optional saved preview.',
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
          DropdownButtonFormField<String>(
            initialValue: _mode,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Background mode',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(
                value: 'transparent',
                child: Text('Transparent'),
              ),
              DropdownMenuItem(value: 'color', child: Text('Solid color')),
            ],
            onChanged: (value) =>
                setState(() => _mode = value ?? 'transparent'),
          ),
          if (_mode == 'color') ...[
            const SizedBox(height: 12),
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
                      border: Border.all(
                        color: theme.colorScheme.outlineVariant,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),
          Text(
            'Tolerance: ${_tolerance.round()}',
            style: theme.textTheme.titleSmall,
          ),
          Slider(
            value: _tolerance,
            min: 0,
            max: 64,
            divisions: 64,
            label: '${_tolerance.round()}',
            onChanged: (value) => setState(() => _tolerance = value),
          ),
          Text(
            'Padding: ${_padding.round()} px',
            style: theme.textTheme.titleSmall,
          ),
          Slider(
            value: _padding,
            min: 0,
            max: 64,
            divisions: 64,
            label: '${_padding.round()} px',
            onChanged: (value) => setState(() => _padding = value),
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
                : const Icon(Icons.crop_free),
            label: const Text('Trim Image'),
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
                      'Trim result',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Original: ${result.originalWidth}×'
                      '${result.originalHeight}',
                    ),
                    Text('Trimmed: ${result.width}×${result.height}'),
                    Text(
                      'Removed: L${result.removedLeft} T${result.removedTop} '
                      'R${result.removedRight} B${result.removedBottom}',
                    ),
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
