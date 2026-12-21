import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/services/file_service.dart';
import '../core/tools/image_bloom.dart';
import '../image_base64/image_base64_screen.dart' show formatImageSize;

class ImageBloomScreen extends StatefulWidget {
  const ImageBloomScreen({super.key});

  @override
  State<ImageBloomScreen> createState() => _ImageBloomScreenState();
}

class _ImageBloomScreenState extends State<ImageBloomScreen> {
  final _radiusController = TextEditingController(text: '8');
  final _qualityController = TextEditingController(text: '92');
  File? _selectedFile;
  Uint8List? _selectedBytes;
  File? _resultFile;
  int _resultSize = 0;
  double _threshold = 0.6;
  double _intensity = 0.6;
  String _outputFormat = 'png';
  bool _isProcessing = false;
  String _error = '';

  @override
  void dispose() {
    _radiusController.dispose();
    _qualityController.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    final file = await FileService.pickImage();
    if (file == null) return;
    try {
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      setState(() {
        _selectedFile = file;
        _selectedBytes = bytes;
        _resultFile = null;
        _resultSize = 0;
        _error = '';
      });
    } catch (error) {
      if (mounted) setState(() => _error = 'Could not read image: $error');
    }
  }

  Future<void> _applyBloom() async {
    final file = _selectedFile;
    if (file == null) return;
    final radius = int.tryParse(_radiusController.text.trim());
    if (radius == null) {
      setState(() => _error = 'Enter a valid integer blur radius.');
      return;
    }
    final quality = int.tryParse(_qualityController.text.trim());
    if (_outputFormat != 'png' &&
        (quality == null || quality < 1 || quality > 100)) {
      setState(() => _error = 'JPEG quality must be between 1 and 100.');
      return;
    }
    setState(() {
      _isProcessing = true;
      _error = '';
    });
    try {
      final result = await ImageBloom.applyFile(
        file,
        threshold: _threshold,
        radius: radius,
        intensity: _intensity,
        outputFormat: _outputFormat,
        jpegQuality: _outputFormat == 'png' ? 92 : quality!,
      );
      final resultSize = await result.length();
      if (!mounted) return;
      setState(() {
        _resultFile = result;
        _resultSize = resultSize;
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Saved: ${result.path}')));
    } on FormatException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } on ArgumentError catch (error) {
      if (mounted) setState(() => _error = '${error.message}');
    } catch (error) {
      if (mounted) setState(() => _error = 'Error: $error');
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  String _fileName(File file) => file.path.split(RegExp(r'[\\/]')).last;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final selectedFile = _selectedFile;
    final selectedBytes = _selectedBytes;
    return Scaffold(
      appBar: AppBar(title: const Text('Image Bloom')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Create a soft glow around bright image regions by extracting '
            'highlights, blurring them, and screen-blending the bloom back.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          if (selectedFile != null && selectedBytes != null) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Selected image', style: theme.textTheme.labelMedium),
                    Text(_fileName(selectedFile)),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.memory(
                        selectedBytes,
                        height: 140,
                        fit: BoxFit.contain,
                        errorBuilder: (_, _, _) => const SizedBox(height: 70),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
          FilledButton.icon(
            onPressed: _isProcessing ? null : _pickFile,
            icon: const Icon(Icons.image_outlined),
            label: Text(selectedFile == null ? 'Pick image' : 'Change image'),
          ),
          const SizedBox(height: 12),
          Text(
            'Threshold: ${(_threshold * 100).round()}%',
            style: theme.textTheme.labelLarge,
          ),
          Slider(
            value: _threshold,
            min: 0,
            max: 1,
            divisions: 20,
            label: '${(_threshold * 100).round()}%',
            onChanged: (value) => setState(() => _threshold = value),
          ),
          TextField(
            controller: _radiusController,
            keyboardType: TextInputType.number,
            onChanged: (_) {
              if (_error.isNotEmpty) setState(() => _error = '');
            },
            decoration: const InputDecoration(
              labelText: 'Radius',
              helperText: 'Blur radius in pixels (0–50).',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Intensity: ${_intensity.toStringAsFixed(2)}',
            style: theme.textTheme.labelLarge,
          ),
          Slider(
            value: _intensity,
            min: 0,
            max: 2,
            divisions: 40,
            label: _intensity.toStringAsFixed(2),
            onChanged: (value) => setState(() => _intensity = value),
          ),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _outputFormat,
            decoration: const InputDecoration(
              labelText: 'Output format',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(value: 'png', child: Text('PNG')),
              DropdownMenuItem(value: 'jpg', child: Text('JPEG')),
            ],
            onChanged: (value) {
              setState(() {
                _outputFormat = value ?? 'png';
                _error = '';
              });
            },
          ),
          if (_outputFormat != 'png') ...[
            const SizedBox(height: 12),
            TextField(
              controller: _qualityController,
              keyboardType: TextInputType.number,
              onChanged: (_) {
                if (_error.isNotEmpty) setState(() => _error = '');
              },
              decoration: const InputDecoration(
                labelText: 'JPEG quality',
                helperText: '1–100, higher keeps more detail.',
                border: OutlineInputBorder(),
              ),
            ),
          ],
          if (_error.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              _error,
              style: theme.textTheme.bodySmall?.copyWith(color: Colors.red),
            ),
          ],
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _isProcessing || selectedFile == null
                ? null
                : _applyBloom,
            icon: _isProcessing
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.auto_fix_high),
            label: const Text('Apply Bloom'),
          ),
          if (_resultFile != null) ...[
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Bloomed image',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(_fileName(_resultFile!)),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.file(
                        _resultFile!,
                        height: 150,
                        fit: BoxFit.contain,
                        errorBuilder: (_, _, _) => const SizedBox(height: 60),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Output size: ${formatImageSize(_resultSize)}',
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        FilledButton.tonalIcon(
                          onPressed: () => FileService.share(_resultFile!),
                          icon: const Icon(Icons.share_outlined),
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
