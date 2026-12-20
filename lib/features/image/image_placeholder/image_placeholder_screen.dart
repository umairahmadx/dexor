import 'dart:io';

import 'package:flutter/material.dart';

import '../../../core/services/file_service.dart';
import '../core/tools/image_placeholder.dart';

class ImagePlaceholderScreen extends StatefulWidget {
  const ImagePlaceholderScreen({super.key});

  @override
  State<ImagePlaceholderScreen> createState() => _ImagePlaceholderScreenState();
}

class _ImagePlaceholderScreenState extends State<ImagePlaceholderScreen> {
  final _widthController = TextEditingController(text: '800');
  final _heightController = TextEditingController(text: '600');
  final _labelController = TextEditingController();
  final _backgroundController = TextEditingController(text: '#3B82F6');
  final _textColorController = TextEditingController(text: '#FFFFFF');
  String _outputFormat = 'png';
  File? _resultFile;
  String _error = '';
  bool _isGenerating = false;

  @override
  void dispose() {
    _widthController.dispose();
    _heightController.dispose();
    _labelController.dispose();
    _backgroundController.dispose();
    _textColorController.dispose();
    super.dispose();
  }

  (int, int, int)? _parseColor(String input) {
    var hex = input.trim().replaceFirst('#', '');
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

  Future<void> _generate() async {
    final width = int.tryParse(_widthController.text.trim());
    final height = int.tryParse(_heightController.text.trim());
    if (width == null || height == null) {
      setState(() => _error = 'Enter valid numeric width and height.');
      return;
    }
    final background = _parseColor(_backgroundController.text);
    if (background == null) {
      setState(() => _error = 'Enter a valid background hex color.');
      return;
    }
    final textColor = _parseColor(_textColorController.text);
    if (textColor == null) {
      setState(() => _error = 'Enter a valid text hex color.');
      return;
    }
    setState(() {
      _isGenerating = true;
      _error = '';
    });
    try {
      final file = await ImagePlaceholder.generateFile(
        width: width,
        height: height,
        label: _labelController.text,
        backgroundRed: background.$1,
        backgroundGreen: background.$2,
        backgroundBlue: background.$3,
        textRed: textColor.$1,
        textGreen: textColor.$2,
        textBlue: textColor.$3,
        outputFormat: _outputFormat,
      );
      if (!mounted) return;
      setState(() => _resultFile = file);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Saved: ${file.path}')));
    } on ArgumentError catch (error) {
      if (mounted) setState(() => _error = '${error.message}');
    } catch (error) {
      if (mounted) setState(() => _error = 'Error: $error');
    } finally {
      if (mounted) setState(() => _isGenerating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Image Placeholder')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _widthController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Width',
                    suffixText: 'px',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _heightController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Height',
                    suffixText: 'px',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _labelController,
            decoration: const InputDecoration(
              labelText: 'Label (optional)',
              hintText: 'Defaults to WIDTHxHEIGHT',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _backgroundController,
                  decoration: const InputDecoration(
                    labelText: 'Background color (hex)',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _textColorController,
                  decoration: const InputDecoration(
                    labelText: 'Text color (hex)',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text('Format', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'png', label: Text('PNG')),
              ButtonSegment(value: 'jpg', label: Text('JPG')),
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
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: _isGenerating ? null : _generate,
            icon: _isGenerating
                ? const SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.add_photo_alternate_outlined),
            label: const Text('Generate Placeholder'),
          ),
          if (_resultFile != null) ...[
            const SizedBox(height: 24),
            Text('Preview', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Image.file(
                      _resultFile!,
                      height: 220,
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _resultFile!.path.split('/').last,
                      style: theme.textTheme.bodySmall,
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
