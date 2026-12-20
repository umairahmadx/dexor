import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/services/file_service.dart';
import '../core/tools/barcode_generator.dart';

class BarcodeGeneratorScreen extends StatefulWidget {
  const BarcodeGeneratorScreen({super.key});

  @override
  State<BarcodeGeneratorScreen> createState() => _BarcodeGeneratorScreenState();
}

class _BarcodeGeneratorScreenState extends State<BarcodeGeneratorScreen> {
  final _dataController = TextEditingController(text: 'DEXOR-2026');
  BarcodeFormat _format = BarcodeFormat.code39;
  Uint8List? _previewBytes;
  File? _savedFile;
  String _error = '';
  bool _isGenerating = false;

  @override
  void dispose() {
    _dataController.dispose();
    super.dispose();
  }

  Future<void> _generate() async {
    setState(() {
      _isGenerating = true;
      _error = '';
    });
    try {
      final image = BarcodeGenerator.render(
        _dataController.text,
        _format,
        moduleWidth: _format == BarcodeFormat.code39 ? 3 : 4,
        height: _format == BarcodeFormat.code39 ? 140 : 170,
      );
      final bytes = BarcodeGenerator.encodePng(image);
      final directory = await getApplicationDocumentsDirectory();
      final fileName =
          'barcode_${_format.name}_${DateTime.now().millisecondsSinceEpoch}.png';
      final file = File('${directory.path}/$fileName');
      await file.writeAsBytes(bytes);
      if (!mounted) return;
      setState(() {
        _previewBytes = bytes;
        _savedFile = file;
      });
    } on FormatException catch (error) {
      if (mounted) {
        setState(() {
          _previewBytes = null;
          _savedFile = null;
          _error = error.message;
        });
      }
    } on ArgumentError catch (error) {
      if (mounted) {
        setState(() {
          _previewBytes = null;
          _savedFile = null;
          _error = '${error.message}';
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _previewBytes = null;
          _savedFile = null;
          _error = 'Error: $error';
        });
      }
    } finally {
      if (mounted) setState(() => _isGenerating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Barcode Generator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          DropdownButtonFormField<BarcodeFormat>(
            initialValue: _format,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Format',
              border: OutlineInputBorder(),
            ),
            items: [
              for (final format in BarcodeFormat.values)
                DropdownMenuItem(value: format, child: Text(format.label)),
            ],
            onChanged: (value) {
              if (value == null) return;
              setState(() {
                _format = value;
                _error = '';
                _previewBytes = null;
                _savedFile = null;
                if (value == BarcodeFormat.ean13 &&
                    _dataController.text.trim().length > 13) {
                  _dataController.text = '4006381333931';
                }
              });
            },
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _dataController,
            decoration: InputDecoration(
              labelText: 'Data to encode',
              helperText: _format == BarcodeFormat.code39
                  ? 'Uppercase A-Z, 0-9, space, and - . \$ / + %'
                  : 'Enter 12 or 13 digits; a missing check digit is calculated.',
              border: const OutlineInputBorder(),
            ),
            autocorrect: false,
            textCapitalization: TextCapitalization.characters,
            onChanged: (_) {
              if (_error.isNotEmpty) setState(() => _error = '');
            },
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: _isGenerating ? null : _generate,
            icon: _isGenerating
                ? const SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.qr_code_2),
            label: const Text('Generate Barcode'),
          ),
          if (_error.isNotEmpty) ...[
            const SizedBox(height: 16),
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
          if (_previewBytes != null && _savedFile != null) ...[
            const SizedBox(height: 24),
            Text('Barcode Preview', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      color: Colors.white,
                      padding: const EdgeInsets.all(8),
                      child: Image.memory(
                        _previewBytes!,
                        height: 160,
                        fit: BoxFit.contain,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _savedFile!.path.split('/').last,
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        FilledButton.tonalIcon(
                          onPressed: () => FileService.share(_savedFile!),
                          icon: const Icon(Icons.share),
                          label: const Text('Share'),
                        ),
                        FilledButton.tonalIcon(
                          onPressed: () => FileService.open(_savedFile!),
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
