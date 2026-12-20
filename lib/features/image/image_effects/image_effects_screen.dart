import 'dart:io';

import 'package:flutter/material.dart';

import '../../../core/services/file_service.dart';
import '../core/tools/image_effects.dart';

class ImageEffectsScreen extends StatefulWidget {
  const ImageEffectsScreen({super.key});

  @override
  State<ImageEffectsScreen> createState() => _ImageEffectsScreenState();
}

class _ImageEffectsScreenState extends State<ImageEffectsScreen> {
  File? _selectedFile;
  File? _resultFile;
  bool _isProcessing = false;
  ImageEffectPreset _preset = ImageEffectPreset.none;
  double _brightness = 0;
  double _contrast = 0;
  double _saturation = 0;
  String _outputFormat = 'jpg';

  Future<void> _pickFile() async {
    final file = await FileService.pickImage();
    if (file == null) return;
    setState(() {
      _selectedFile = file;
      _resultFile = null;
    });
  }

  Future<void> _apply() async {
    if (_selectedFile == null) return;
    setState(() => _isProcessing = true);
    try {
      final result = await ImageEffects.applyFile(
        _selectedFile!,
        config: ImageEffectConfig(
          preset: _preset,
          brightness: _brightness,
          contrast: _contrast,
          saturation: _saturation,
        ),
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
      appBar: AppBar(title: const Text('Image Effects')),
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
          Text('Preset', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          DropdownButtonFormField<ImageEffectPreset>(
            initialValue: _preset,
            decoration: const InputDecoration(
              labelText: 'Effect preset',
              border: OutlineInputBorder(),
            ),
            items: [
              for (final preset in ImageEffectPreset.values)
                DropdownMenuItem(value: preset, child: Text(preset.label)),
            ],
            onChanged: (value) =>
                setState(() => _preset = value ?? ImageEffectPreset.none),
          ),
          const SizedBox(height: 16),
          Text(
            'Brightness: ${_brightness.round()}',
            style: theme.textTheme.titleMedium,
          ),
          Slider(
            value: _brightness,
            min: -100,
            max: 100,
            divisions: 40,
            label: '${_brightness.round()}',
            onChanged: (value) => setState(() => _brightness = value),
          ),
          Text(
            'Contrast: ${_contrast.round()}',
            style: theme.textTheme.titleMedium,
          ),
          Slider(
            value: _contrast,
            min: -100,
            max: 100,
            divisions: 40,
            label: '${_contrast.round()}',
            onChanged: (value) => setState(() => _contrast = value),
          ),
          Text(
            'Saturation: ${_saturation.round()}',
            style: theme.textTheme.titleMedium,
          ),
          Slider(
            value: _saturation,
            min: -100,
            max: 100,
            divisions: 40,
            label: '${_saturation.round()}',
            onChanged: (value) => setState(() => _saturation = value),
          ),
          const SizedBox(height: 16),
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
                : const Text('Apply Effects'),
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
