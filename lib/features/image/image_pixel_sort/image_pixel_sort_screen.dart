import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/services/file_service.dart';
import '../core/tools/image_pixel_sort.dart';
import '../image_base64/image_base64_screen.dart' show formatImageSize;

class ImagePixelSortScreen extends StatefulWidget {
  const ImagePixelSortScreen({super.key});

  @override
  State<ImagePixelSortScreen> createState() => _ImagePixelSortScreenState();
}

class _ImagePixelSortScreenState extends State<ImagePixelSortScreen> {
  final _qualityController = TextEditingController(text: '92');
  File? _selectedFile;
  Uint8List? _selectedBytes;
  File? _resultFile;
  int _resultSize = 0;
  String _direction = 'horizontal';
  String _sortBy = 'luminance';
  bool _ascending = true;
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

  Future<void> _applyPixelSort() async {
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
      final result = await ImagePixelSort.applyFile(
        file,
        direction: _direction,
        sortBy: _sortBy,
        ascending: _ascending,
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
      appBar: AppBar(title: const Text('Image Pixel Sort')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Create glitch-style pixel sorting effects by ordering each row '
            'or column of pixels by luminance or a color channel.',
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
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: _direction,
                  decoration: const InputDecoration(
                    labelText: 'Direction',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'horizontal',
                      child: Text('Horizontal'),
                    ),
                    DropdownMenuItem(
                      value: 'vertical',
                      child: Text('Vertical'),
                    ),
                  ],
                  onChanged: (value) =>
                      setState(() => _direction = value ?? 'horizontal'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: _sortBy,
                  decoration: const InputDecoration(
                    labelText: 'Sort by',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'luminance',
                      child: Text('Luminance'),
                    ),
                    DropdownMenuItem(value: 'red', child: Text('Red')),
                    DropdownMenuItem(value: 'green', child: Text('Green')),
                    DropdownMenuItem(value: 'blue', child: Text('Blue')),
                  ],
                  onChanged: (value) =>
                      setState(() => _sortBy = value ?? 'luminance'),
                ),
              ),
            ],
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Ascending order'),
            subtitle: const Text('Darkest or lowest channel values first.'),
            value: _ascending,
            onChanged: (value) => setState(() => _ascending = value),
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
                : _applyPixelSort,
            icon: _isProcessing
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.sort),
            label: const Text('Apply Pixel Sort'),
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
                      'Pixel-sorted image',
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
