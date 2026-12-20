import 'dart:io';

import 'package:flutter/material.dart';

import '../../../core/services/file_service.dart';
import '../core/tools/image_frame.dart';

class ImageFrameScreen extends StatefulWidget {
  const ImageFrameScreen({super.key});

  @override
  State<ImageFrameScreen> createState() => _ImageFrameScreenState();
}

class _ImageFrameScreenState extends State<ImageFrameScreen> {
  final _colorController = TextEditingController(text: '#FFFFFF');
  File? _selectedFile;
  File? _resultFile;
  bool _isProcessing = false;
  double _borderWidth = 24;
  double _cornerRadius = 24;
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
      setState(() => _error = 'Enter a valid hex color, e.g. #FFFFFF.');
      return;
    }
    setState(() {
      _isProcessing = true;
      _error = '';
    });
    try {
      final (r, g, b) = color;
      final result = await ImageFrame.applyFile(
        _selectedFile!,
        borderWidth: _borderWidth.round(),
        red: r,
        green: g,
        blue: b,
        cornerRadius: _cornerRadius.round(),
        outputFormat: _outputFormat,
      );
      if (!mounted) return;
      setState(() => _resultFile = result);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Saved: ${result.path}')));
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
    final color = _parseColor();
    return Scaffold(
      appBar: AppBar(title: const Text('Image Border & Corners')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_selectedFile != null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Selected File', style: theme.textTheme.labelMedium),
                    Text(_selectedFile!.path.split('/').last),
                    const SizedBox(height: 8),
                    Image.file(
                      _selectedFile!,
                      height: 160,
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    ),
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
          Text(
            'Border width: ${_borderWidth.round()} px',
            style: theme.textTheme.titleSmall,
          ),
          Slider(
            value: _borderWidth,
            min: 0,
            max: 80,
            divisions: 80,
            label: '${_borderWidth.round()} px',
            onChanged: (value) => setState(() => _borderWidth = value),
          ),
          const SizedBox(height: 8),
          Text(
            'Corner radius: ${_cornerRadius.round()} px',
            style: theme.textTheme.titleSmall,
          ),
          Slider(
            value: _cornerRadius,
            min: 0,
            max: 120,
            divisions: 120,
            label: '${_cornerRadius.round()} px',
            onChanged: (value) => setState(() => _cornerRadius = value),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: color == null
                      ? Colors.grey
                      : Color.fromARGB(255, color.$1, color.$2, color.$3),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: theme.colorScheme.outline),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _colorController,
                  decoration: const InputDecoration(
                    labelText: 'Border color (hex)',
                    hintText: '#FFFFFF',
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (_) => setState(() => _error = ''),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text('Output Format', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(
                value: 'png',
                label: Text('PNG (transparent corners)'),
              ),
              ButtonSegment(value: 'jpg', label: Text('JPG (white corners)')),
            ],
            selected: {_outputFormat},
            onSelectionChanged: (selection) =>
                setState(() => _outputFormat = selection.first),
          ),
          if (_error.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              _error,
              style: theme.textTheme.bodySmall?.copyWith(color: Colors.red),
            ),
          ],
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _isProcessing || _selectedFile == null ? null : _apply,
            child: _isProcessing
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Apply Border & Corners'),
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
                    CheckerboardPreview(file: _resultFile!),
                    const SizedBox(height: 8),
                    Text(_resultFile!.path.split('/').last),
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

class CheckerboardPreview extends StatelessWidget {
  const CheckerboardPreview({required this.file, super.key});

  final File file;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      child: Image.file(
        file,
        height: 200,
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => const SizedBox(height: 120),
      ),
    );
  }
}
