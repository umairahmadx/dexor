import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/services/file_service.dart';
import '../core/tools/image_crt_effect.dart';
import '../image_base64/image_base64_screen.dart' show formatImageSize;

class ImageCrtEffectScreen extends StatefulWidget {
  const ImageCrtEffectScreen({super.key});

  @override
  State<ImageCrtEffectScreen> createState() => _ImageCrtEffectScreenState();
}

class _ImageCrtEffectScreenState extends State<ImageCrtEffectScreen> {
  final _qualityController = TextEditingController(text: '92');
  File? _selectedFile;
  Uint8List? _selectedBytes;
  File? _resultFile;
  int _resultSize = 0;
  int _scanlineSpacing = 3;
  double _scanlineStrength = 0.35;
  int _chromaShift = 1;
  double _vignette = 0.3;
  String _outputFormat = 'png';
  bool _isProcessing = false;
  String _error = '';

  @override
  void dispose() {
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

  Future<void> _applyEffect() async {
    final file = _selectedFile;
    if (file == null) return;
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
      final result = await ImageCrtEffect.applyFile(
        file,
        scanlineSpacing: _scanlineSpacing,
        scanlineStrength: _scanlineStrength,
        chromaShift: _chromaShift,
        vignette: _vignette,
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
    final scanlinePercent = (_scanlineStrength * 100).round();
    final vignettePercent = (_vignette * 100).round();
    return Scaffold(
      appBar: AppBar(title: const Text('Image CRT Effect')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Add a retro CRT display look with RGB chroma shift, horizontal '
            'scanlines, and a soft vignette, with PNG or JPEG output.',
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
            'Scanline spacing: $_scanlineSpacing px',
            style: theme.textTheme.labelLarge,
          ),
          Slider(
            value: _scanlineSpacing.toDouble(),
            min: 2,
            max: 10,
            divisions: 8,
            label: '$_scanlineSpacing px',
            onChanged: (value) =>
                setState(() => _scanlineSpacing = value.round().clamp(2, 10)),
          ),
          Text(
            'Scanline strength: $scanlinePercent%',
            style: theme.textTheme.labelLarge,
          ),
          Slider(
            value: _scanlineStrength,
            min: 0,
            max: 1,
            divisions: 20,
            label: '$scanlinePercent%',
            onChanged: (value) => setState(() => _scanlineStrength = value),
          ),
          Text(
            'Chroma shift: $_chromaShift px',
            style: theme.textTheme.labelLarge,
          ),
          Slider(
            value: _chromaShift.toDouble(),
            min: 0,
            max: 12,
            divisions: 12,
            label: '$_chromaShift px',
            onChanged: (value) =>
                setState(() => _chromaShift = value.round().clamp(0, 12)),
          ),
          Text(
            'Vignette: $vignettePercent%',
            style: theme.textTheme.labelLarge,
          ),
          Slider(
            value: _vignette,
            min: 0,
            max: 1,
            divisions: 20,
            label: '$vignettePercent%',
            onChanged: (value) => setState(() => _vignette = value),
          ),
          const SizedBox(height: 8),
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
            onChanged: (value) => setState(() {
              _outputFormat = value ?? 'png';
              _error = '';
            }),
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
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ],
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _isProcessing || selectedFile == null
                ? null
                : _applyEffect,
            icon: _isProcessing
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.blur_on),
            label: const Text('Apply CRT Effect'),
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
                      'CRT image',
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
