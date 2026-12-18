import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;

import '../../../core/services/file_service.dart';
import '../core/tools/background_remover.dart';

class BackgroundRemoverScreen extends StatefulWidget {
  const BackgroundRemoverScreen({super.key});

  @override
  State<BackgroundRemoverScreen> createState() =>
      _BackgroundRemoverScreenState();
}

class _BackgroundRemoverScreenState extends State<BackgroundRemoverScreen> {
  File? _selectedFile;
  File? _resultFile;
  bool _isProcessing = false;
  double _threshold = 0.5;
  bool _replaceBackground = false;
  Color _backgroundColor = Colors.white;

  static const _backgroundChoices = [
    Colors.white,
    Colors.black,
    Color(0xFF4D9FFF),
    Color(0xFF00D68F),
    Color(0xFFFF4D4D),
  ];

  Future<void> _pickFile() async {
    final file = await FileService.pickImage();
    if (file != null) {
      setState(() {
        _selectedFile = file;
        _resultFile = null;
      });
    }
  }

  Future<void> _removeBackground() async {
    if (_selectedFile == null) return;
    setState(() => _isProcessing = true);

    try {
      final File result;
      if (_replaceBackground) {
        result = await BackgroundRemover.replaceBackground(
          inputFile: _selectedFile!,
          bgColor: img.ColorRgb8(
            (_backgroundColor.r * 255).round(),
            (_backgroundColor.g * 255).round(),
            (_backgroundColor.b * 255).round(),
          ),
          threshold: _threshold,
        );
      } else {
        result = await BackgroundRemover.removeBackground(
          inputFile: _selectedFile!,
          threshold: _threshold,
        );
      }

      if (mounted) {
        setState(() => _resultFile = result);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Background removed: ${result.path}')),
        );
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
      appBar: AppBar(title: const Text('Background Remover')),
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
          Text('Segmentation Threshold', style: theme.textTheme.titleMedium),
          Slider(
            value: _threshold,
            min: 0.1,
            max: 1.0,
            divisions: 18,
            label: _threshold.toStringAsFixed(2),
            onChanged: (v) => setState(() => _threshold = v),
          ),
          const SizedBox(height: 8),
          Text(
            'Lower = more background preserved; higher = more background removed.',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: const Text('Replace background with a solid color'),
            subtitle: const Text('Off = output a transparent PNG.'),
            value: _replaceBackground,
            onChanged: (v) => setState(() => _replaceBackground = v),
          ),
          if (_replaceBackground)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final color in _backgroundChoices)
                  InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => setState(() => _backgroundColor = color),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: _backgroundColor == color
                              ? theme.colorScheme.primary
                              : theme.colorScheme.outlineVariant,
                          width: _backgroundColor == color ? 3 : 1,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _isProcessing || _selectedFile == null
                ? null
                : _removeBackground,
            child: _isProcessing
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Remove Background'),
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
