import 'dart:io';

import 'package:flutter/material.dart';

import '../../../core/services/file_service.dart';
import '../core/tools/image_overlay.dart';

class ImageOverlayScreen extends StatefulWidget {
  const ImageOverlayScreen({super.key});

  @override
  State<ImageOverlayScreen> createState() => _ImageOverlayScreenState();
}

class _ImageOverlayScreenState extends State<ImageOverlayScreen> {
  final _offsetXController = TextEditingController(text: '0');
  final _offsetYController = TextEditingController(text: '0');
  File? _backgroundFile;
  File? _overlayFile;
  File? _resultFile;
  ImageOverlayResult? _result;
  bool _isProcessing = false;
  String _position = 'center';
  double _opacity = 1;
  double _scale = 1;
  String _outputFormat = 'png';
  String _error = '';

  @override
  void dispose() {
    _offsetXController.dispose();
    _offsetYController.dispose();
    super.dispose();
  }

  Future<void> _pickBackground() async {
    final file = await FileService.pickImage();
    if (file == null) return;
    setState(() {
      _backgroundFile = file;
      _resultFile = null;
      _result = null;
      _error = '';
    });
  }

  Future<void> _pickOverlay() async {
    final file = await FileService.pickImage();
    if (file == null) return;
    setState(() {
      _overlayFile = file;
      _resultFile = null;
      _result = null;
      _error = '';
    });
  }

  Future<void> _apply() async {
    if (_backgroundFile == null || _overlayFile == null) return;
    final offsetX = int.tryParse(_offsetXController.text.trim());
    if (offsetX == null) {
      setState(() => _error = 'Offset X must be a whole number.');
      return;
    }
    final offsetY = int.tryParse(_offsetYController.text.trim());
    if (offsetY == null) {
      setState(() => _error = 'Offset Y must be a whole number.');
      return;
    }
    setState(() {
      _isProcessing = true;
      _error = '';
    });
    try {
      final outcome = await ImageOverlay.applyFiles(
        _backgroundFile!,
        _overlayFile!,
        position: _position,
        offsetX: offsetX,
        offsetY: offsetY,
        opacity: _opacity,
        scale: _scale,
        outputFormat: _outputFormat,
      );
      if (!mounted) return;
      setState(() {
        _resultFile = outcome.file;
        _result = outcome.result;
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Saved: ${outcome.file.path}')));
    } on FormatException catch (caught) {
      if (mounted) setState(() => _error = caught.message);
    } on ArgumentError catch (caught) {
      if (mounted) setState(() => _error = '${caught.message}');
    } catch (error) {
      if (mounted) setState(() => _error = 'Error: $error');
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final result = _result;
    final resultFile = _resultFile;
    return Scaffold(
      appBar: AppBar(title: const Text('Image Overlay')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Composite an overlay image onto a background image with anchor '
            'positioning, pixel offsets, scaling, opacity, and PNG or JPEG '
            'output.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _isProcessing ? null : _pickBackground,
            icon: const Icon(Icons.wallpaper),
            label: Text(
              _backgroundFile == null
                  ? 'Pick Background Image'
                  : 'Change Background Image',
            ),
          ),
          if (_backgroundFile != null) ...[
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Background Image',
                      style: theme.textTheme.labelMedium,
                    ),
                    Text(_backgroundFile!.path.split(RegExp(r'[\\/]')).last),
                    const SizedBox(height: 8),
                    Image.file(
                      _backgroundFile!,
                      height: 100,
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          FilledButton.tonalIcon(
            onPressed: _isProcessing ? null : _pickOverlay,
            icon: const Icon(Icons.layers_outlined),
            label: Text(
              _overlayFile == null
                  ? 'Pick Overlay Image'
                  : 'Change Overlay Image',
            ),
          ),
          if (_overlayFile != null) ...[
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Overlay Image', style: theme.textTheme.labelMedium),
                    Text(_overlayFile!.path.split(RegExp(r'[\\/]')).last),
                    const SizedBox(height: 8),
                    Image.file(
                      _overlayFile!,
                      height: 80,
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            initialValue: _position,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Position',
              border: OutlineInputBorder(),
            ),
            items: [
              for (final entry in imageOverlayPositions.entries)
                DropdownMenuItem(value: entry.key, child: Text(entry.value)),
            ],
            onChanged: (value) => setState(() => _position = value ?? 'center'),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _offsetXController,
                  keyboardType: const TextInputType.numberWithOptions(
                    signed: true,
                  ),
                  style: const TextStyle(fontFamily: 'monospace'),
                  decoration: const InputDecoration(
                    labelText: 'Offset X',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _offsetYController,
                  keyboardType: const TextInputType.numberWithOptions(
                    signed: true,
                  ),
                  style: const TextStyle(fontFamily: 'monospace'),
                  decoration: const InputDecoration(
                    labelText: 'Offset Y',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Opacity: ${(_opacity * 100).round()}%',
            style: theme.textTheme.titleSmall,
          ),
          Slider(
            value: _opacity,
            min: 0,
            max: 1,
            divisions: 100,
            label: '${(_opacity * 100).round()}%',
            onChanged: (value) => setState(() => _opacity = value),
          ),
          Text(
            'Scale: ${_scale.toStringAsFixed(2)}×',
            style: theme.textTheme.titleSmall,
          ),
          Slider(
            value: _scale,
            min: 0.05,
            max: 4,
            divisions: 79,
            label: '${_scale.toStringAsFixed(2)}×',
            onChanged: (value) => setState(() => _scale = value),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            initialValue: _outputFormat,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Output format',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(value: 'png', child: Text('PNG')),
              DropdownMenuItem(value: 'jpg', child: Text('JPEG')),
            ],
            onChanged: (value) =>
                setState(() => _outputFormat = value ?? 'png'),
          ),
          const SizedBox(height: 8),
          if (_error.isNotEmpty) ...[
            Text(
              _error,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
            const SizedBox(height: 8),
          ],
          FilledButton.icon(
            onPressed:
                _backgroundFile == null || _overlayFile == null || _isProcessing
                ? null
                : _apply,
            icon: _isProcessing
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.layers),
            label: const Text('Composite Images'),
          ),
          if (result != null && resultFile != null) ...[
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Overlay result',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(result.summary),
                    Text('Output format: ${_outputFormat.toUpperCase()}'),
                    const SizedBox(height: 8),
                    Image.file(
                      resultFile,
                      height: 140,
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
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
