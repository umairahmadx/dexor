import 'dart:io';

import 'package:flutter/material.dart';

import '../../../core/services/file_service.dart';
import '../core/tools/social_media_resizer.dart';

class SocialMediaResizerScreen extends StatefulWidget {
  const SocialMediaResizerScreen({super.key});

  @override
  State<SocialMediaResizerScreen> createState() =>
      _SocialMediaResizerScreenState();
}

class _SocialMediaResizerScreenState extends State<SocialMediaResizerScreen> {
  File? _selectedFile;
  File? _resultFile;
  bool _isProcessing = false;
  SocialPreset? _selectedPreset;
  int _quality = 90;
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

  Future<void> _resize() async {
    if (_selectedFile == null || _selectedPreset == null) return;
    setState(() => _isProcessing = true);

    try {
      final result = await SocialMediaResizer.resizeToPreset(
        inputFile: _selectedFile!,
        preset: _selectedPreset!,
        quality: _quality,
        outputFormat: _outputFormat,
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
    final presetsByPlatform = <String, List<SocialPreset>>{};
    for (final preset in SocialMediaResizer.presets) {
      presetsByPlatform.putIfAbsent(preset.platform, () => []).add(preset);
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Social Media Resizer')),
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
          Row(
            children: [
              Expanded(
                child: Text(
                  'Select Platform',
                  style: theme.textTheme.titleMedium,
                ),
              ),
              if (_selectedPreset != null)
                Chip(label: Text(_selectedPreset!.label)),
            ],
          ),
          const SizedBox(height: 12),
          for (final entry in presetsByPlatform.entries)
            ExpansionTile(
              title: Text(entry.key),
              children: [
                for (final preset in entry.value)
                  ListTile(
                    title: Text(preset.label),
                    subtitle: Text(
                      '${preset.width} × ${preset.height}',
                      style: theme.textTheme.bodySmall,
                    ),
                    trailing: _selectedPreset == preset
                        ? Icon(Icons.check, color: theme.colorScheme.primary)
                        : null,
                    onTap: () => setState(() {
                      _selectedPreset = preset;
                      _resultFile = null;
                    }),
                  ),
              ],
            ),
          const SizedBox(height: 16),
          Text('Quality: $_quality%', style: theme.textTheme.titleMedium),
          Slider(
            value: _quality.toDouble(),
            min: 10,
            max: 100,
            divisions: 90,
            label: '$_quality%',
            onChanged: (v) => setState(() => _quality = v.toInt()),
          ),
          const SizedBox(height: 8),
          Text('Output Format', style: theme.textTheme.titleMedium),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'jpg', label: Text('JPG')),
              ButtonSegment(value: 'png', label: Text('PNG')),
            ],
            selected: {_outputFormat},
            onSelectionChanged: (v) => setState(() => _outputFormat = v.first),
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed:
                _isProcessing ||
                    _selectedFile == null ||
                    _selectedPreset == null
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
                      '${_selectedPreset!.width} × ${_selectedPreset!.height} · '
                      '${_resultFile!.path.split('/').last}',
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
