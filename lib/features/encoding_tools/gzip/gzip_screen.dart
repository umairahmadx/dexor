import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const int gzipMaxInputBytes = 1000000;
const int gzipMaxOutputBytes = 1000000;
const int gzipMaxCompressedBytes = 2000000;

Uint8List gzipCompressBytes(List<int> bytes, {int level = 6}) {
  if (level < 0 || level > 9) {
    throw ArgumentError('Gzip compression level must be between 0 and 9.');
  }
  if (bytes.length > gzipMaxInputBytes) {
    throw ArgumentError('Gzip input must be at most $gzipMaxInputBytes bytes.');
  }
  for (final byte in bytes) {
    if (byte < 0 || byte > 255) {
      throw ArgumentError('Gzip input bytes must be between 0 and 255.');
    }
  }
  try {
    return GZipEncoder().encodeBytes(bytes, level: level);
  } catch (_) {
    throw const FormatException('Unable to compress data as gzip.');
  }
}

Uint8List gunzipBytes(
  List<int> bytes, {
  int maxOutputBytes = gzipMaxOutputBytes,
}) {
  if (maxOutputBytes < 1 || maxOutputBytes > 10000000) {
    throw ArgumentError('Maximum output size must be between 1 and 10000000.');
  }
  if (bytes.length > gzipMaxCompressedBytes) {
    throw ArgumentError(
      'Gzip input must be at most $gzipMaxCompressedBytes bytes.',
    );
  }
  for (final byte in bytes) {
    if (byte < 0 || byte > 255) {
      throw ArgumentError('Gzip input bytes must be between 0 and 255.');
    }
  }
  if (bytes.length < 18) {
    throw const FormatException('Gzip data is truncated or empty.');
  }
  if (bytes[0] != 0x1F || bytes[1] != 0x8B) {
    throw const FormatException('Input is not gzip data (missing 1F 8B).');
  }
  final isize =
      bytes[bytes.length - 4] |
      (bytes[bytes.length - 3] << 8) |
      (bytes[bytes.length - 2] << 16) |
      (bytes[bytes.length - 1] << 24);
  if (isize > maxOutputBytes) {
    throw ArgumentError(
      'Decompressed output would exceed $maxOutputBytes bytes.',
    );
  }
  Uint8List decoded;
  try {
    decoded = const GZipDecoder().decodeBytes(bytes, verify: true);
  } catch (_) {
    throw const FormatException('Invalid or corrupt gzip data.');
  }
  if (decoded.length > maxOutputBytes) {
    throw ArgumentError('Decompressed output exceeds $maxOutputBytes bytes.');
  }
  return decoded;
}

String _cleanGzipBase64(String input) {
  var text = input.trim();
  if (text.toLowerCase().startsWith('data:')) {
    final comma = text.indexOf(',');
    if (comma > 0 &&
        text.substring(0, comma).toLowerCase().contains(';base64')) {
      text = text.substring(comma + 1);
    }
  }
  return text.replaceAll(RegExp(r'\s+'), '');
}

String gzipCompressTextToBase64(String text, {int level = 6}) {
  final bytes = utf8.encode(text);
  final compressed = gzipCompressBytes(bytes, level: level);
  return base64Encode(compressed);
}

String gzipDecompressBase64ToText(
  String input, {
  int maxOutputBytes = gzipMaxOutputBytes,
}) {
  if (input.length > 4000000) {
    throw ArgumentError(
      'Base64 gzip input must be at most 4000000 characters.',
    );
  }
  final cleaned = _cleanGzipBase64(input);
  if (cleaned.isEmpty) {
    throw const FormatException('Gzip Base64 input is required.');
  }
  List<int> compressed;
  try {
    compressed = base64Decode(cleaned);
  } on FormatException {
    throw const FormatException('Input is not valid Base64.');
  }
  final decoded = gunzipBytes(compressed, maxOutputBytes: maxOutputBytes);
  try {
    return utf8.decode(decoded);
  } on FormatException {
    throw const FormatException('Decompressed data is not valid UTF-8 text.');
  }
}

class GzipScreen extends StatefulWidget {
  const GzipScreen({super.key});

  @override
  State<GzipScreen> createState() => _GzipScreenState();
}

class _GzipScreenState extends State<GzipScreen> {
  final _compressController = TextEditingController(
    text:
        'Dexor compresses and decompresses text offline with gzip.\n'
        'No data leaves your device.\n',
  );
  final _decompressController = TextEditingController(
    text: 'H4sIAAAAAAACA/NIzcnJV0grys9VSK/KLFDkAgAjjaI0EQAAAA==',
  );
  bool _compress = true;

  @override
  void dispose() {
    _compressController.dispose();
    _decompressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var output = '';
    var details = '';
    var error = '';
    try {
      if (_compress) {
        final source = utf8.encode(_compressController.text);
        final compressed = gzipCompressBytes(source);
        output = base64Encode(compressed);
        final ratio = source.isEmpty
            ? '0%'
            : '${(compressed.length / source.length * 100).toStringAsFixed(1)}%';
        details =
            'Text: ${source.length} bytes · Gzip: ${compressed.length} bytes · '
            'Ratio: $ratio';
      } else {
        output = gzipDecompressBase64ToText(_decompressController.text);
        details = 'Text: ${utf8.encode(output).length} bytes';
      }
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    final report =
        '${_compress ? 'Gzip Base64' : 'Decompressed text'}:\n$output\n$details';
    return Scaffold(
      appBar: AppBar(title: const Text('Gzip Compressor / Decompressor')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Compress UTF-8 text into Base64-encoded gzip data or decompress '
            'Base64 gzip back to text using the standard gzip format.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: true, label: Text('Compress')),
              ButtonSegment(value: false, label: Text('Decompress')),
            ],
            selected: {_compress},
            onSelectionChanged: (selection) =>
                setState(() => _compress = selection.first),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _compress ? _compressController : _decompressController,
            minLines: 5,
            maxLines: 12,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            decoration: InputDecoration(
              labelText: _compress ? 'Plain text' : 'Gzip Base64',
              alignLabelWithHint: true,
              border: const OutlineInputBorder(),
            ),
          ),
          if (error.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              error,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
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
                          _compress ? 'Gzip Base64' : 'Decompressed text',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: report),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SelectableText(
                    output,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12,
                    ),
                  ),
                  if (details.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(details, style: theme.textTheme.bodySmall),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
