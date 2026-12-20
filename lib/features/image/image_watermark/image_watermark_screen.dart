import 'dart:io';

import 'package:flutter/material.dart';

import '../../../core/services/file_service.dart';
import '../core/tools/image_watermark.dart';

class ImageWatermarkScreen extends StatefulWidget {
  const ImageWatermarkScreen({super.key});

  @override
  State<ImageWatermarkScreen> createState() => _ImageWatermarkScreenState();
}

class _ImageWatermarkScreenState extends State<ImageWatermarkScreen> {
  final _textController = TextEditingController(text: 'DEXOR');
  File? _selectedFile;
  File? _resultFile;
  bool _isProcessing = false;
  ImageWatermarkPosition _position = ImageWatermarkPosition.bottomRight;
  ImageWatermarkSize _size = ImageWatermarkSize.medium;
  String _color = 'white';
  double _opacity = 0.6;
  String _outputFormat = 'jpg';

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    final file = await FileService.pickImage();
    if (file == null) return;
    setState(() {
      _selectedFile = file;
      _resultFile = null;
    });
  }

  (int, int, int) _rgb() {
    return switch (_color) {
      'black' => (0, 0, 0),
      'red' => (220, 30, 30),
      'blue' => (30, 100, 230),
      'gray' => (160, 160, 160),
      _ => (255, 255, 255),
    };
  }

  Future<void> _apply() async {
    if (_selectedFile == null) return;
    final text = _textController.text;
    if (text.trim().isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Enter watermark text.')));
      return;
    }
    setState(() => _isProcessing = true);
    try {
      final (r, g, b) = _rgb();
      final result = await ImageWatermark.applyFile(
        _selectedFile!,
        text: text,
        position: _position,
        size: _size,
        opacity: _opacity,
        red: r,
        green: g,
        blue: b,
        outputFormat: _outputFormat,
      );
      if (!mounted) return;
      setState(() => _resultFile = result);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Saved: ${result.path}')));
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $error')));
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Image Watermark')),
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
                      height: 180,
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
          TextField(
            controller: _textController,
            decoration: const InputDecoration(
              labelText: 'Watermark text',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<ImageWatermarkPosition>(
            initialValue: _position,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Position',
              border: OutlineInputBorder(),
            ),
            items: [
              for (final position in ImageWatermarkPosition.values)
                DropdownMenuItem(value: position, child: Text(position.label)),
            ],
            onChanged: (value) => setState(
              () => _position = value ?? ImageWatermarkPosition.bottomRight,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<ImageWatermarkSize>(
                  initialValue: _size,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Text size',
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    for (final size in ImageWatermarkSize.values)
                      DropdownMenuItem(value: size, child: Text(size.label)),
                  ],
                  onChanged: (value) => setState(
                    () => _size = value ?? ImageWatermarkSize.medium,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _color,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Text color',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'white', child: Text('White')),
                    DropdownMenuItem(value: 'black', child: Text('Black')),
                    DropdownMenuItem(value: 'gray', child: Text('Gray')),
                    DropdownMenuItem(value: 'red', child: Text('Red')),
                    DropdownMenuItem(value: 'blue', child: Text('Blue')),
                  ],
                  onChanged: (value) =>
                      setState(() => _color = value ?? 'white'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Opacity: ${(_opacity * 100).round()}%',
            style: theme.textTheme.titleMedium,
          ),
          Slider(
            value: _opacity,
            min: 0.05,
            max: 1.0,
            divisions: 19,
            label: '${(_opacity * 100).round()}%',
            onChanged: (value) => setState(() => _opacity = value),
          ),
          const SizedBox(height: 8),
          Text('Output Format', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'jpg', label: Text('JPG')),
              ButtonSegment(value: 'png', label: Text('PNG')),
            ],
            selected: {_outputFormat},
            onSelectionChanged: (selection) =>
                setState(() => _outputFormat = selection.first),
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _isProcessing || _selectedFile == null ? null : _apply,
            child: _isProcessing
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Add Watermark'),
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
