import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;

import '../../../core/services/file_service.dart';
import '../core/tools/transparent_png_maker.dart';

class TransparentPngScreen extends StatefulWidget {
  const TransparentPngScreen({super.key});

  @override
  State<TransparentPngScreen> createState() => _TransparentPngScreenState();
}

class _TransparentPngScreenState extends State<TransparentPngScreen> {
  final _hexController = TextEditingController(text: 'FFFFFF');
  File? _selectedFile;
  File? _resultFile;
  bool _isProcessing = false;
  Color _targetColor = Colors.white;
  int _tolerance = 30;
  bool _feather = true;
  String _hexError = '';

  static const _colorChoices = [
    Colors.white,
    Colors.black,
    Color(0xFF00FF00),
    Color(0xFF4D9FFF),
    Color(0xFFFF4D4D),
  ];

  @override
  void dispose() {
    _hexController.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    final file = await FileService.pickImage();
    if (file != null) {
      setState(() {
        _selectedFile = file;
        _resultFile = null;
      });
    }
  }

  void _setHex(String input) {
    final clean = input.replaceAll('#', '').trim();
    if (!RegExp(r'^[0-9a-fA-F]{6}$').hasMatch(clean)) {
      setState(() => _hexError = 'Enter 6 hex digits');
      return;
    }
    final value = int.parse(clean, radix: 16);
    setState(() {
      _targetColor = Color(0xFF000000 | value);
      _hexError = '';
    });
  }

  Future<void> _removeColor() async {
    if (_selectedFile == null) return;
    setState(() => _isProcessing = true);
    try {
      final argb = _targetColor.toARGB32();
      final result = await TransparentPngMaker.removeColorBackground(
        inputFile: _selectedFile!,
        targetColor: img.ColorRgb8(
          (argb >> 16) & 0xFF,
          (argb >> 8) & 0xFF,
          argb & 0xFF,
        ),
        tolerance: _tolerance,
        feather: _feather,
      );
      if (mounted) setState(() => _resultFile = result);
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
      appBar: AppBar(title: const Text('Transparent PNG Maker')),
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
          Text(
            'Background color to remove',
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final color in _colorChoices)
                InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () {
                    final argb = color.toARGB32();
                    final hex =
                        ((argb >> 16) & 0xFF)
                            .toRadixString(16)
                            .padLeft(2, '0') +
                        ((argb >> 8) & 0xFF).toRadixString(16).padLeft(2, '0') +
                        (argb & 0xFF).toRadixString(16).padLeft(2, '0');
                    _hexController.text = hex.toUpperCase();
                    setState(() {
                      _targetColor = color;
                      _hexError = '';
                    });
                  },
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: _targetColor == color
                            ? theme.colorScheme.primary
                            : theme.colorScheme.outlineVariant,
                        width: _targetColor == color ? 3 : 1,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _hexController,
            onChanged: _setHex,
            decoration: InputDecoration(
              labelText: 'Or enter hex color',
              prefixText: '#',
              errorText: _hexError.isEmpty ? null : _hexError,
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          Text('Tolerance: $_tolerance', style: theme.textTheme.titleSmall),
          Slider(
            value: _tolerance.toDouble(),
            min: 0,
            max: 150,
            divisions: 30,
            label: '$_tolerance',
            onChanged: (v) => setState(() => _tolerance = v.round()),
          ),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: const Text('Feather edge'),
            value: _feather,
            onChanged: (v) => setState(() => _feather = v),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _isProcessing || _selectedFile == null
                ? null
                : _removeColor,
            child: _isProcessing
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Remove Background Color'),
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
                    Container(
                      height: 200,
                      color: Colors.grey.shade200,
                      child: Image.file(
                        _resultFile!,
                        fit: BoxFit.contain,
                        errorBuilder: (_, _, _) => const SizedBox.shrink(),
                      ),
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
