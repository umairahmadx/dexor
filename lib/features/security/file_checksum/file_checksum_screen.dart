import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/widgets/shared_widgets.dart';

const _checksumAlgorithms = ['MD5', 'SHA-1', 'SHA-256', 'SHA-512'];

/// Computes a hexadecimal digest for the given bytes and algorithm.
String computeChecksum(Uint8List bytes, String algorithm) {
  final Digest digest;
  switch (algorithm.toUpperCase()) {
    case 'MD5':
      digest = md5.convert(bytes);
    case 'SHA-1':
    case 'SHA1':
      digest = sha1.convert(bytes);
    case 'SHA-256':
    case 'SHA256':
      digest = sha256.convert(bytes);
    case 'SHA-512':
    case 'SHA512':
      digest = sha512.convert(bytes);
    default:
      throw ArgumentError.value(
        algorithm,
        'algorithm',
        'Unsupported algorithm',
      );
  }
  return digest.toString();
}

String normalizeDigest(String input) {
  return input.replaceAll(RegExp(r'\s+'), '').toLowerCase();
}

/// Returns true when [expected] is a non-empty match for [actual].
bool checksumMatches(String expected, String actual) {
  final normalized = normalizeDigest(expected);
  if (normalized.isEmpty) return false;
  return normalized == normalizeDigest(actual);
}

class FileChecksumScreen extends StatefulWidget {
  const FileChecksumScreen({super.key});

  @override
  State<FileChecksumScreen> createState() => _FileChecksumScreenState();
}

class _FileChecksumScreenState extends State<FileChecksumScreen> {
  final _expectedController = TextEditingController();
  String? _fileName;
  int? _fileSize;
  Map<String, String> _digests = const {};
  String _error = '';
  bool _isProcessing = false;

  @override
  void dispose() {
    _expectedController.dispose();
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
        _fileSize = data.lengthInBytes;
        _digests = {
          for (final algorithm in _checksumAlgorithms)
            algorithm: computeChecksum(data, algorithm),
        };
      });
    } catch (error) {
      if (mounted) setState(() => _error = 'Error: $error');
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  String get _allDigests => _digests.entries
      .map((entry) => '${entry.key}: ${entry.value}')
      .join('\n');

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final expected = _expectedController.text.trim();
    return Scaffold(
      appBar: AppBar(
        title: const Text('File Checksum'),
        actions: [
          if (_digests.isNotEmpty) CopyButton(text: _allDigests, label: 'Copy'),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_fileName != null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Selected File', style: theme.textTheme.labelMedium),
                    Text(_fileName!),
                    if (_fileSize != null)
                      Text(
                        '$_fileSize bytes',
                        style: theme.textTheme.bodySmall,
                      ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _isProcessing ? null : _pickFile,
            icon: const Icon(Icons.folder_open),
            label: _isProcessing
                ? const Text('Hashing...')
                : const Text('Pick File'),
          ),
          if (_error.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              _error,
              style: theme.textTheme.bodyMedium?.copyWith(color: Colors.red),
            ),
          ],
          const SizedBox(height: 24),
          TextField(
            controller: _expectedController,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Expected checksum (optional)',
              helperText: 'Paste a digest to verify against every algorithm',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 20),
          if (_digests.isNotEmpty)
            for (final entry in _digests.entries)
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
                              entry.key,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          if (checksumMatches(expected, entry.value))
                            const Chip(
                              avatar: Icon(Icons.check, size: 16),
                              label: Text('Match'),
                            ),
                          IconButton(
                            tooltip: 'Copy ${entry.key}',
                            icon: const Icon(Icons.copy),
                            onPressed: () {
                              Clipboard.setData(
                                ClipboardData(text: entry.value),
                              );
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('${entry.key} copied.')),
                              );
                            },
                          ),
                        ],
                      ),
                      SelectableText(
                        entry.value,
                        style: const TextStyle(fontFamily: 'monospace'),
                      ),
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }
}
