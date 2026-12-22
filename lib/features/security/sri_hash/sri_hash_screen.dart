import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const sriAlgorithms = <String>['sha256', 'sha384', 'sha512'];
const sriAlgorithmLabels = <String, String>{
  'sha256': 'SHA-256',
  'sha384': 'SHA-384',
  'sha512': 'SHA-512',
};

/// Computes a Subresource Integrity value (`sha256-<base64>` etc.) for bytes.
String computeSriHash(List<int> bytes, {String algorithm = 'sha256'}) {
  final normalized = algorithm.toLowerCase().replaceAll('-', '');
  final Digest digest;
  switch (normalized) {
    case 'sha256':
      digest = sha256.convert(bytes);
    case 'sha384':
      digest = sha384.convert(bytes);
    case 'sha512':
      digest = sha512.convert(bytes);
    default:
      throw ArgumentError('Algorithm must be SHA-256, SHA-384, or SHA-512.');
  }
  return '$normalized-${base64.encode(digest.bytes)}';
}

/// Computes SRI hashes for every supported algorithm.
Map<String, String> computeAllSriHashes(List<int> bytes) {
  return {
    for (final algorithm in sriAlgorithms)
      algorithm: computeSriHash(bytes, algorithm: algorithm),
  };
}

class SriHashScreen extends StatefulWidget {
  const SriHashScreen({super.key});

  @override
  State<SriHashScreen> createState() => _SriHashScreenState();
}

class _SriHashScreenState extends State<SriHashScreen> {
  final _contentController = TextEditingController(
    text: 'console.log("hello");',
  );
  String _algorithm = 'sha256';
  String? _fileName;
  List<int>? _fileBytes;
  bool _isProcessing = false;
  String _error = '';

  @override
  void dispose() {
    _contentController.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    setState(() {
      _error = '';
      _isProcessing = true;
    });
    try {
      final result = await FilePicker.pickFiles(withData: true);
      final picked = result == null || result.files.isEmpty
          ? null
          : result.files.first;
      if (picked == null) return;
      Uint8List? bytes = picked.bytes;
      if (bytes == null && picked.path != null) {
        bytes = await File(picked.path!).readAsBytes();
      }
      if (bytes == null) {
        throw Exception('Could not read the selected file.');
      }
      final data = bytes;
      if (!mounted) return;
      setState(() {
        _fileName = picked.name;
        _fileBytes = data;
      });
    } catch (error) {
      if (mounted) setState(() => _error = 'Error: $error');
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final content = _contentController.text;
    final bytes = _fileBytes ?? utf8.encode(content);
    final hasContent = _fileBytes != null || content.isNotEmpty;
    final hashes = hasContent
        ? computeAllSriHashes(bytes)
        : const <String, String>{};
    final selected = hasContent ? hashes[_algorithm] ?? '' : '';
    return Scaffold(
      appBar: AppBar(title: const Text('SRI Hash Generator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Generate Subresource Integrity hashes for text or local files to '
            'verify scripts and stylesheets with an integrity attribute.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _contentController,
            minLines: 4,
            maxLines: 8,
            onChanged: (_) {
              setState(() {
                _fileName = null;
                _fileBytes = null;
                _error = '';
              });
            },
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Content input',
              hintText: 'Paste file content or text to hash…',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _isProcessing ? null : _pickFile,
            icon: const Icon(Icons.folder_open),
            label: Text(_isProcessing ? 'Reading…' : 'Pick file'),
          ),
          if (_fileName != null) ...[
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Selected file', style: theme.textTheme.labelMedium),
                    Text(_fileName!),
                    if (_fileBytes != null)
                      Text(
                        '${_fileBytes!.length} bytes',
                        style: theme.textTheme.bodySmall,
                      ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _algorithm,
            decoration: const InputDecoration(
              labelText: 'Algorithm',
              border: OutlineInputBorder(),
            ),
            items: sriAlgorithms
                .map(
                  (algorithm) => DropdownMenuItem(
                    value: algorithm,
                    child: Text(sriAlgorithmLabels[algorithm]!),
                  ),
                )
                .toList(),
            onChanged: (value) =>
                setState(() => _algorithm = value ?? 'sha256'),
          ),
          if (_error.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              _error,
              style: theme.textTheme.bodyMedium?.copyWith(color: Colors.red),
            ),
          ],
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Integrity hashes',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (hasContent) CopyButton(text: selected),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (!hasContent)
                    Text(
                      'Enter content or pick a file to compute an integrity hash.',
                      style: theme.textTheme.bodySmall,
                    )
                  else ...[
                    Text(
                      _fileBytes != null
                          ? 'Source: ${_fileName ?? 'file'}'
                          : 'Source: text input',
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 8),
                    SelectableText(
                      selected,
                      style: const TextStyle(fontFamily: 'monospace'),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Script tag example',
                      style: theme.textTheme.labelLarge,
                    ),
                    const SizedBox(height: 4),
                    SelectableText(
                      '<script src="app.js"\n'
                      '  integrity="$selected"\n'
                      '  crossorigin="anonymous"></script>',
                      style: const TextStyle(fontFamily: 'monospace'),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(
            info: [
              sriAlgorithmLabels[_algorithm]!,
              hasContent ? '${bytes.length} byte(s)' : 'Awaiting content',
            ],
          ),
        ],
      ),
    );
  }
}
