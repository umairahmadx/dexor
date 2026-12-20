import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/services/file_service.dart';
import '../../../core/widgets/shared_widgets.dart';
import '../core/tools/image_ascii.dart';

class ImageAsciiScreen extends StatefulWidget {
  const ImageAsciiScreen({super.key});

  @override
  State<ImageAsciiScreen> createState() => _ImageAsciiScreenState();
}

class _ImageAsciiScreenState extends State<ImageAsciiScreen> {
  Uint8List? _sourceBytes;
  File? _sourceFile;
  File? _savedFile;
  String _output = '';
  String _error = '';
  double _width = 80;
  bool _invert = false;
  String _rampName = 'Classic';

  Future<void> _pickFile() async {
    final file = await FileService.pickImage();
    if (file == null) return;
    try {
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      setState(() {
        _sourceFile = file;
        _sourceBytes = bytes;
        _savedFile = null;
        _error = '';
        _output = '';
      });
      _convert();
    } catch (error) {
      if (mounted) setState(() => _error = 'Could not read image: $error');
    }
  }

  void _convert() {
    final bytes = _sourceBytes;
    if (bytes == null) return;
    try {
      final output = imageBytesToAscii(
        bytes,
        width: _width.round(),
        invert: _invert,
        ramp: asciiRamps[_rampName]!,
      );
      setState(() {
        _output = output;
        _savedFile = null;
        _error = '';
      });
    } on FormatException catch (error) {
      setState(() {
        _output = '';
        _error = error.message;
      });
    } catch (error) {
      setState(() {
        _output = '';
        _error = 'Error: $error';
      });
    }
  }

  Future<void> _saveText() async {
    if (_output.isEmpty) return;
    try {
      final directory = await getApplicationDocumentsDirectory();
      final file = File(
        '${directory.path}/ascii_art_${DateTime.now().millisecondsSinceEpoch}.txt',
      );
      await file.writeAsString(_output);
      if (!mounted) return;
      setState(() => _savedFile = file);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Saved: ${file.path}')));
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $error')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Image ASCII Art'),
        actions: [
          if (_output.isNotEmpty) CopyButton(text: _output, label: 'Copy'),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
            child: Column(
              children: [
                Row(
                  children: [
                    FilledButton.icon(
                      onPressed: _pickFile,
                      icon: const Icon(Icons.image),
                      label: Text(
                        _sourceFile == null ? 'Pick Image' : 'Change Image',
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _rampName,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Character set',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        items: [
                          for (final name in asciiRamps.keys)
                            DropdownMenuItem(value: name, child: Text(name)),
                        ],
                        onChanged: (value) {
                          setState(() => _rampName = value ?? 'Classic');
                          _convert();
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilterChip(
                      label: const Text('Invert'),
                      selected: _invert,
                      onSelected: (value) {
                        setState(() => _invert = value);
                        _convert();
                      },
                    ),
                  ],
                ),
                Row(
                  children: [
                    Text('Width: ${_width.round()} chars'),
                    Expanded(
                      child: Slider(
                        value: _width,
                        min: 20,
                        max: 160,
                        divisions: 28,
                        label: '${_width.round()}',
                        onChanged: (value) {
                          setState(() => _width = value);
                          _convert();
                        },
                      ),
                    ),
                  ],
                ),
                if (_sourceFile != null)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      _sourceFile!.path.split('/').last,
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
              ],
            ),
          ),
          if (_error.isNotEmpty)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                _error,
                style: theme.textTheme.bodySmall?.copyWith(color: Colors.red),
              ),
            ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: _output.isEmpty
                    ? Center(
                        child: Text(
                          'Pick an image to generate ASCII art.',
                          style: theme.textTheme.bodyMedium,
                        ),
                      )
                    : SingleChildScrollView(
                        padding: const EdgeInsets.all(12),
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: SelectableText(
                            _output,
                            style: const TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 10,
                              height: 1.1,
                            ),
                          ),
                        ),
                      ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            child: Wrap(
              spacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: _output.isEmpty ? null : _saveText,
                  icon: const Icon(Icons.save_alt),
                  label: const Text('Save .txt'),
                ),
                if (_savedFile != null) ...[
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
              ],
            ),
          ),
        ],
      ),
    );
  }
}
