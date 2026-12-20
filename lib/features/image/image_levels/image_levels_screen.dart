import 'dart:io';

import 'package:flutter/material.dart';

import '../../../core/services/file_service.dart';
import '../core/tools/image_levels.dart';

class ImageLevelsScreen extends StatefulWidget {
  const ImageLevelsScreen({super.key});

  @override
  State<ImageLevelsScreen> createState() => _ImageLevelsScreenState();
}

class _ImageLevelsScreenState extends State<ImageLevelsScreen> {
  File? _selectedFile;
  File? _resultFile;
  bool _isProcessing = false;
  int _inputBlack = 0;
  int _inputWhite = 255;
  double _gamma = 1.0;
  int _outputBlack = 0;
  int _outputWhite = 255;
  String _outputFormat = 'png';
  String _error = '';

  Future<void> _pickFile() async {
    final file = await FileService.pickImage();
    if (file == null) return;
    setState(() {
      _selectedFile = file;
      _resultFile = null;
      _error = '';
    });
  }

  void _resetLevels() {
    setState(() {
      _inputBlack = 0;
      _inputWhite = 255;
      _gamma = 1.0;
      _outputBlack = 0;
      _outputWhite = 255;
      _error = '';
    });
  }

  Future<void> _apply() async {
    if (_selectedFile == null) return;
    final config = ImageLevelsConfig(
      inputBlack: _inputBlack,
      inputWhite: _inputWhite,
      gamma: _gamma,
      outputBlack: _outputBlack,
      outputWhite: _outputWhite,
    );
    try {
      config.validate();
    } on ArgumentError catch (error) {
      setState(() => _error = '${error.message}');
      return;
    }
    setState(() {
      _isProcessing = true;
      _error = '';
    });
    try {
      final result = await ImageLevels.applyFile(
        _selectedFile!,
        config: config,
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
    return Scaffold(
      appBar: AppBar(
        title: const Text('Image Levels'),
        actions: [
          if (_selectedFile != null)
            TextButton(
              onPressed: _isProcessing ? null : _resetLevels,
              child: const Text('Reset'),
            ),
        ],
      ),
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
            label: Text(_selectedFile == null ? 'Pick Image' : 'Change Image'),
          ),
          if (_resultFile != null) ...[
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Result', style: theme.textTheme.labelMedium),
                    Text(_resultFile!.path.split('/').last),
                    const SizedBox(height: 8),
                    Image.file(
                      _resultFile!,
                      height: 160,
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 24),
          Text('Input black: $_inputBlack', style: theme.textTheme.titleSmall),
          Slider(
            value: _inputBlack.toDouble(),
            min: 0,
            max: 254,
            divisions: 254,
            label: '$_inputBlack',
            onChanged: (value) => setState(() {
              _inputBlack = value.round();
              _error = '';
            }),
          ),
          Text('Input white: $_inputWhite', style: theme.textTheme.titleSmall),
          Slider(
            value: _inputWhite.toDouble(),
            min: 1,
            max: 255,
            divisions: 254,
            label: '$_inputWhite',
            onChanged: (value) => setState(() {
              _inputWhite = value.round();
              _error = '';
            }),
          ),
          Text(
            'Gamma: ${_gamma.toStringAsFixed(1)}',
            style: theme.textTheme.titleSmall,
          ),
          Slider(
            value: _gamma,
            min: 0.1,
            max: 3.0,
            divisions: 29,
            label: _gamma.toStringAsFixed(1),
            onChanged: (value) => setState(() {
              _gamma = value;
              _error = '';
            }),
          ),
          Text(
            'Output black: $_outputBlack',
            style: theme.textTheme.titleSmall,
          ),
          Slider(
            value: _outputBlack.toDouble(),
            min: 0,
            max: 255,
            divisions: 255,
            label: '$_outputBlack',
            onChanged: (value) => setState(() {
              _outputBlack = value.round();
              _error = '';
            }),
          ),
          Text(
            'Output white: $_outputWhite',
            style: theme.textTheme.titleSmall,
          ),
          Slider(
            value: _outputWhite.toDouble(),
            min: 0,
            max: 255,
            divisions: 255,
            label: '$_outputWhite',
            onChanged: (value) => setState(() {
              _outputWhite = value.round();
              _error = '';
            }),
          ),
          const SizedBox(height: 16),
          Text('Output Format', style: theme.textTheme.titleMedium),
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
          const SizedBox(height: 16),
          if (_error.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                _error,
                style: theme.textTheme.bodySmall?.copyWith(color: Colors.red),
              ),
            ),
          FilledButton.icon(
            onPressed: _isProcessing || _selectedFile == null ? null : _apply,
            icon: _isProcessing
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.tune),
            label: const Text('Apply Levels'),
          ),
        ],
      ),
    );
  }
}
