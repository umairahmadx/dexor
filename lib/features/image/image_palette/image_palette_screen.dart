import 'dart:io';

import 'package:flutter/material.dart';

import '../../../core/services/file_service.dart';
import '../../../core/widgets/shared_widgets.dart';
import '../core/tools/image_palette.dart';

class ImagePaletteScreen extends StatefulWidget {
  const ImagePaletteScreen({super.key});

  @override
  State<ImagePaletteScreen> createState() => _ImagePaletteScreenState();
}

class _ImagePaletteScreenState extends State<ImagePaletteScreen> {
  File? _selectedFile;
  ImagePaletteResult? _result;
  String _error = '';
  bool _isProcessing = false;
  int _colorCount = 6;
  String _exportFormat = 'css';

  Future<void> _pickFile() async {
    final file = await FileService.pickImage();
    if (file == null) return;
    setState(() {
      _selectedFile = file;
      _result = null;
      _error = '';
    });
    await _process();
  }

  Future<void> _process() async {
    final file = _selectedFile;
    if (file == null) return;
    setState(() {
      _isProcessing = true;
      _error = '';
    });
    try {
      final result = await ImagePalette.extractFile(
        file,
        colorCount: _colorCount,
      );
      if (!mounted) return;
      setState(() {
        _result = result;
        _error = result.colors.isEmpty
            ? 'No opaque pixels were found in the image.'
            : '';
      });
    } on FormatException catch (error) {
      if (mounted) {
        setState(() {
          _result = null;
          _error = error.message;
        });
      }
    } on ArgumentError catch (error) {
      if (mounted) {
        setState(() {
          _result = null;
          _error = '${error.message}';
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _result = null;
          _error = 'Error: $error';
        });
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final result = _result;
    final exported = result?.export(_exportFormat) ?? '';
    return Scaffold(
      appBar: AppBar(
        title: const Text('Image Palette Extractor'),
        actions: [
          if (exported.isNotEmpty) CopyButton(text: exported, label: 'Copy'),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              FilledButton.icon(
                onPressed: _isProcessing ? null : _pickFile,
                icon: const Icon(Icons.image_search),
                label: Text(
                  _selectedFile == null ? 'Pick Image' : 'Change Image',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DropdownButtonFormField<int>(
                  initialValue: _colorCount,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Color count',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: const [
                    DropdownMenuItem(value: 4, child: Text('4 colors')),
                    DropdownMenuItem(value: 6, child: Text('6 colors')),
                    DropdownMenuItem(value: 8, child: Text('8 colors')),
                    DropdownMenuItem(value: 12, child: Text('12 colors')),
                  ],
                  onChanged: (value) {
                    setState(() => _colorCount = value ?? 6);
                    if (_selectedFile != null) _process();
                  },
                ),
              ),
            ],
          ),
          if (_selectedFile != null) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.file(
                _selectedFile!,
                height: 160,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => const SizedBox(height: 120),
              ),
            ),
          ],
          if (_isProcessing)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            ),
          if (_error.isNotEmpty) ...[
            const SizedBox(height: 12),
            Card(
              color: theme.colorScheme.errorContainer,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  _error,
                  style: TextStyle(color: theme.colorScheme.onErrorContainer),
                ),
              ),
            ),
          ],
          if (result != null && result.colors.isNotEmpty) ...[
            const SizedBox(height: 20),
            Text(
              'Dominant Colors',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final color in result.colors)
                  Card(
                    child: SizedBox(
                      width: 150,
                      child: Padding(
                        padding: const EdgeInsets.all(10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              height: 56,
                              decoration: BoxDecoration(
                                color: Color.fromARGB(
                                  255,
                                  color.red,
                                  color.green,
                                  color.blue,
                                ),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: theme.colorScheme.outlineVariant,
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    color.hex,
                                    style: theme.textTheme.labelLarge?.copyWith(
                                      fontFamily: 'monospace',
                                    ),
                                  ),
                                ),
                                CopyButton(text: color.hex, label: 'Copy'),
                              ],
                            ),
                            Text(color.rgb, style: theme.textTheme.bodySmall),
                            Text(
                              '${color.percentage.toStringAsFixed(1)}% '
                              '(${color.count} px)',
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            Text(
              'Export format',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'css', label: Text('CSS')),
                ButtonSegment(value: 'json', label: Text('JSON')),
                ButtonSegment(value: 'csv', label: Text('CSV')),
              ],
              selected: {_exportFormat},
              onSelectionChanged: (selection) =>
                  setState(() => _exportFormat = selection.first),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 180,
              child: ThemedCodeEditor(
                initialValue: exported,
                onChanged: (_) {},
                readOnly: true,
                minLines: 4,
              ),
            ),
          ],
          if (result != null && result.colors.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'Sampled ${result.sampledPixels} pixels',
              style: theme.textTheme.bodySmall,
            ),
          ],
        ],
      ),
    );
  }
}
